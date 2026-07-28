import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/conversation.dart';
import '../models/message.dart';
import '../network/api_client.dart';
import '../network/conversation_repository.dart';
import '../network/websocket_dispatcher.dart';
import '../network/websocket_manager.dart';
import '../state/escalation_state.dart';
import 'llm_service.dart';
import 'pending_confirmation.dart';

/// 客户端托管引擎
///
/// 监听 WebSocket 消息，当会话处于 hosted 模式时：
/// 1. 检查是否是对方发来的消息（非自己发的）
/// 2. 安全护栏检查
/// 3. 组装上下文（Agent 人设 + 摘要 + 最近消息）
/// 4. 调用 LLM 生成回复
/// 5. 通过 WebSocket 发送回复（sender_type=agent）
class HostingEngine {
  final LLMService _llmService;
  final ConversationRepository _convRepo;
  final WebSocketDispatcher _dispatcher;
  final Dio _apiClient;
  final Ref _ref;

  StreamSubscription? _subscription;
  final Set<String> _processing = {}; // 防止重复处理同一会话

  // 缓存：conversationId -> Conversation（避免每次都查后端）
  final Map<String, Conversation> _convCache = {};
  // 缓存：conversationId -> 最近消息列表（用于组装上下文）
  final Map<String, List<Message>> _msgCache = {};
  // 缓存：conversationId -> 对话摘要（持久化到 SharedPreferences）
  final Map<String, String> _summaryCache = {};

  static const String _summaryPrefKey = 'hosting_summaries';

  HostingEngine(
    this._llmService,
    this._convRepo,
    this._dispatcher,
    this._apiClient,
    this._ref,
  );

  /// 启动引擎
  void start() {
    _subscription?.cancel();
    _subscription = _dispatcher.stream.listen(_onWebSocketEvent);
    _loadSummaries();
    debugPrint('[HostingEngine] Started');
  }

  /// 停止引擎
  void stop() {
    _subscription?.cancel();
    _subscription = null;
    debugPrint('[HostingEngine] Stopped');
  }

  /// 从 SharedPreferences 加载所有摘要
  Future<void> _loadSummaries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_summaryPrefKey);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in map.entries) {
          _summaryCache[entry.key] = entry.value as String;
        }
      }
      debugPrint('[HostingEngine] Loaded ${_summaryCache.length} summaries');
    } catch (e) {
      debugPrint('[HostingEngine] Failed to load summaries: $e');
    }
  }

  /// 持久化摘要到 SharedPreferences
  Future<void> _saveSummaries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(_summaryCache);
      await prefs.setString(_summaryPrefKey, raw);
    } catch (e) {
      debugPrint('[HostingEngine] Failed to save summaries: $e');
    }
  }

  /// 获取会话摘要
  String? getSummary(String conversationId) {
    final summary = _summaryCache[conversationId];
    final msgCount = _msgCache[conversationId]?.length ?? 0;
    debugPrint('[HostingEngine] getSummary: conversationId=$conversationId, summary=${summary != null ? "${summary.length} chars" : "null"}, msgCount=$msgCount');
    return summary;
  }

  /// 主动生成会话摘要（用户进入会话时调用）
  Future<void> generateSummaryIfNeeded(String conversationId) async {
    // 如果已有摘要，不重复生成
    if (_summaryCache[conversationId] != null) {
      debugPrint('[HostingEngine] Summary already exists for $conversationId');
      return;
    }

    // 检查消息数量
    final messages = _msgCache[conversationId] ?? [];
    if (messages.isEmpty) {
      debugPrint('[HostingEngine] No messages in cache for $conversationId');
      return;
    }

    // 如果消息数量超过 5 条，生成摘要
    if (messages.length >= 5) {
      debugPrint('[HostingEngine] Generating summary for $conversationId (${messages.length} messages)');
      await _generateSummary(conversationId, messages);
    } else {
      debugPrint('[HostingEngine] Not enough messages to generate summary (${messages.length} < 5)');
    }
  }

  /// WebSocket 事件处理
  void _onWebSocketEvent(WsMessageEvent event) {
    debugPrint('[HostingEngine] 📨 WebSocket event received: type=${event.type}');
    
    if (event.type != WsMessageType.message) {
      debugPrint('[HostingEngine] ⏭️ Not a message event, skipping');
      return;
    }

    final data = event.data;
    final conversationId = event.conversationId;
    if (conversationId == null) {
      debugPrint('[HostingEngine] ⚠️ No conversationId in event');
      return;
    }

    debugPrint('[HostingEngine] 📋 Processing message for conversation: $conversationId');

    // 解析消息
    final msg = Message.fromJson(data);
    debugPrint('[HostingEngine] 📝 Message parsed: senderType=${msg.senderType}, senderUid=${msg.senderUid}');

    // 只处理对方发来的消息（sender_type=human 且不是当前用户）
    final currentUserId = WebSocketManager.instance.currentUserId;
    debugPrint('[HostingEngine] 👤 Current userId: $currentUserId');
    
    if (msg.senderType != 'human') {
      debugPrint('[HostingEngine] ⏭️ Not a human message (senderType=${msg.senderType}), skipping');
      return;
    }
    if (msg.senderUid == currentUserId) {
      debugPrint('[HostingEngine] ⏭️ Own message, skipping');
      return;
    }

    // 防止重复处理
    if (_processing.contains(conversationId)) {
      debugPrint('[HostingEngine] ⏭️ Already processing this conversation, skipping');
      return;
    }

    debugPrint('[HostingEngine] ✅ Starting to handle incoming message');
    _handleIncomingMessage(conversationId, msg);
  }

  /// 处理收到的消息
  Future<void> _handleIncomingMessage(String conversationId, Message msg) async {
    debugPrint('[HostingEngine] 🔍 Step 1: Adding conversation to processing set');
    _processing.add(conversationId);

    try {
      // 1. 获取会话信息，检查是否处于托管模式
      debugPrint('[HostingEngine] 🔍 Step 2: Getting conversation info for $conversationId');
      final conv = await _getConversation(conversationId);
      if (conv == null) {
        debugPrint('[HostingEngine] ❌ Conversation is null, aborting');
        return;
      }
      debugPrint('[HostingEngine] ✅ Conversation found: mode=${conv.mode}, hostingAgentId=${conv.hostingAgentId}');
      
      if (conv.mode != 'hosted') {
        debugPrint('[HostingEngine] ⏭️ Conversation not in hosted mode (mode=${conv.mode}), aborting');
        return;
      }

      if (conv.hostingAgentId == null || conv.hostingAgentId!.isEmpty) {
        debugPrint('[HostingEngine] ⚠️ Conversation $conversationId is hosted but no agent assigned');
        return;
      }

      // 2. 获取 Agent 人设
      debugPrint('[HostingEngine] 🔍 Step 3: Getting agent persona for agentId=${conv.hostingAgentId}');
      final agentPersona = await _getAgentPersona(conv.hostingAgentId!);
      if (agentPersona == null) {
        debugPrint('[HostingEngine] ❌ Agent ${conv.hostingAgentId} not found, aborting');
        return;
      }
      debugPrint('[HostingEngine] ✅ Agent persona loaded: ${agentPersona.length} chars');

      // 3. 更新消息缓存
      debugPrint('[HostingEngine] 🔍 Step 4: Updating message cache');
      _updateMessageCache(conversationId, msg);
      debugPrint('[HostingEngine] ✅ Message cache updated: ${_msgCache[conversationId]?.length ?? 0} messages');

      // 4. 风险评估
      final content = msg.body.content ?? '';
      debugPrint('[HostingEngine] 🔍 Step 5: Message content: "${content.substring(0, content.length > 50 ? 50 : content.length)}..."');
      
      if (content.isEmpty) {
        debugPrint('[HostingEngine] ⏭️ Empty message content, aborting');
        return;
      }

      debugPrint('[HostingEngine] 🔍 Step 6: Assessing risk level');
      final (riskLevel, riskReason) = _assessRiskLevel(content);
      debugPrint('[HostingEngine] ✅ Risk assessment: level=$riskLevel, reason="$riskReason"');

      // 高风险：暂停托管，进入待确认队列
      if (riskLevel == MessageRiskLevel.high) {
        debugPrint('[HostingEngine] 🚨 HIGH RISK detected: $riskReason');
        debugPrint('[HostingEngine] 🔍 Step 7a: Pausing hosting');
        await _pauseHosting(conversationId, conv);
        
        // 生成草稿回复（让 LLM 生成一个保守的回复）
        debugPrint('[HostingEngine] 🔍 Step 7b: Getting AI configs');
        final configs = await _llmService.getAIConfigs();
        if (configs.isEmpty) {
          debugPrint('[HostingEngine] ❌ No AI configs available');
          return;
        }
        final config = configs.first;
        debugPrint('[HostingEngine] ✅ AI config found: provider=${config.providerId}, model=${config.chatModel}');
        
        debugPrint('[HostingEngine] 🔍 Step 7c: Building LLM context');
        final llmMessages = _buildContext(
          agentPersona,
          _msgCache[conversationId] ?? [],
          conversationId,
          riskLevel: riskLevel,
        );
        debugPrint('[HostingEngine] ✅ LLM context built: ${llmMessages.length} messages');
        
        debugPrint('[HostingEngine] 🔍 Step 7d: Calling LLM with retry');
        final result = await _callLLMWithRetry(config, llmMessages, conversationId);
        if (result == null) {
          debugPrint('[HostingEngine] ❌ LLM call failed');
          return;
        }
        debugPrint('[HostingEngine] ✅ LLM replied: ${result.reply.length} chars');
        
        if (result.reply.isNotEmpty) {
          debugPrint('[HostingEngine] 🔍 Step 7e: Adding to pending confirmation queue');
          _addToPendingConfirmation(
            conversationId: conversationId,
            originalMessage: content,
            draftReply: result.reply,
            riskLevel: riskLevel,
            riskReason: riskReason,
          );
          debugPrint('[HostingEngine] ✅ Added to pending queue');
          
          // 触发接管请求
          debugPrint('[HostingEngine] 🔍 Step 7f: Triggering escalation');
          _triggerEscalation(
            conversationId: conversationId,
            type: EscalationType.guardrail,
            reason: riskReason,
            lastPeerMessage: content,
          );
          debugPrint('[HostingEngine] ✅ Escalation triggered');
        }
        return;
      }

      // 5. 获取 AI 配置
      debugPrint('[HostingEngine] 🔍 Step 7: Getting AI configs');
      final configs = await _llmService.getAIConfigs();
      if (configs.isEmpty) {
        debugPrint('[HostingEngine] ❌ No AI config available');
        return;
      }
      final config = configs.first;
      debugPrint('[HostingEngine] ✅ AI config: provider=${config.providerId}, model=${config.chatModel}');

      // 6. 组装上下文（中风险传入 riskLevel，让 AI 表达"需要确认"）
      debugPrint('[HostingEngine] 🔍 Step 8: Building LLM context');
      final llmMessages = _buildContext(
        agentPersona,
        _msgCache[conversationId] ?? [],
        conversationId,
        riskLevel: riskLevel,
      );
      debugPrint('[HostingEngine] ✅ LLM context: ${llmMessages.length} messages');

      // 7. 调用 LLM（带重试机制）
      debugPrint('[HostingEngine] 🔍 Step 9: Calling LLM');
      final result = await _callLLMWithRetry(config, llmMessages, conversationId);

      if (result == null || result.reply.isEmpty) {
        debugPrint('[HostingEngine] ❌ LLM returned empty reply or failed after retries');
        return;
      }
      debugPrint('[HostingEngine] ✅ LLM reply: "${result.reply.substring(0, result.reply.length > 50 ? 50 : result.reply.length)}..."');

      // 8. 回复风险评估（P1：检查 AI 是否替用户做了承诺）
      if (riskLevel == MessageRiskLevel.low) {
        debugPrint('[HostingEngine] 🔍 Step 10: Assessing reply risk');
        final replyRisk = _assessReplyRisk(result.reply);
        if (replyRisk.containsCommitment) {
          debugPrint('[HostingEngine] 🚨 Reply contains commitment: ${replyRisk.riskyPhrases.join(", ")}');
          // 升级为高风险，进入待确认队列
          debugPrint('[HostingEngine] 🔍 Step 10a: Upgrading to high risk and pausing');
          await _pauseHosting(conversationId, conv);
          debugPrint('[HostingEngine] 🔍 Step 10b: Adding to pending confirmation');
          _addToPendingConfirmation(
            conversationId: conversationId,
            originalMessage: content,
            draftReply: result.reply,
            riskLevel: MessageRiskLevel.high,
            riskReason: 'AI回复包含承诺性内容: ${replyRisk.riskyPhrases.join(", ")}',
          );
          debugPrint('[HostingEngine] ✅ Added to pending queue');
          return;
        }
        debugPrint('[HostingEngine] ✅ Reply risk assessment passed');
      }

      // 9. 通过 WebSocket 发送 Agent 回复
      debugPrint('[HostingEngine] 🔍 Step 11: Sending agent reply via WebSocket');
      WebSocketManager.instance.sendAgentMessage(
        conversationId: conversationId,
        content: result.reply,
        agentId: conv.hostingAgentId,
      );

      debugPrint('[HostingEngine] ✅ Agent replied to $conversationId');
    } catch (e, stackTrace) {
      debugPrint('[HostingEngine] ❌ Error in _handleIncomingMessage: $e');
      debugPrint('[HostingEngine] 📚 Stack trace: $stackTrace');
    } finally {
      debugPrint('[HostingEngine] 🔍 Step 12: Removing conversation from processing set');
      _processing.remove(conversationId);
    }
  }

  /// 获取会话信息（带缓存）
  Future<Conversation?> _getConversation(String conversationId) async {
    if (_convCache.containsKey(conversationId)) {
      return _convCache[conversationId];
    }

    try {
      final conv = await _convRepo.getConversation(conversationId);
      _convCache[conversationId] = conv;
      return conv;
    } catch (e) {
      debugPrint('[HostingEngine] Failed to get conversation: $e');
      return null;
    }
  }

  /// 获取 Agent 人设提示词
  Future<String?> _getAgentPersona(String agentId) async {
    try {
      final response = await _apiClient.get('/v1/agents/$agentId');
      return response.data['persona_prompt'] as String?;
    } catch (e) {
      debugPrint('[HostingEngine] Failed to get agent: $e');
      return null;
    }
  }

  /// 更新消息缓存
  void _updateMessageCache(String conversationId, Message msg) {
    final cache = _msgCache[conversationId] ?? [];
    // 去重
    if (!cache.any((m) => m.id == msg.id)) {
      cache.add(msg);
    }
    // 超过 20 条时，对前 15 条做摘要，保留最近 5 条
    if (cache.length > 20) {
      final toSummarize = cache.sublist(0, 15);
      _msgCache[conversationId] = cache.sublist(15);
      _generateSummary(conversationId, toSummarize);
    } else {
      _msgCache[conversationId] = cache;
    }
  }

  /// 生成对话摘要并持久化
  Future<void> _generateSummary(
    String conversationId,
    List<Message> messages,
  ) async {
    try {
      final configs = await _llmService.getAIConfigs();
      if (configs.isEmpty) return;
      final config = configs.first;

      // 组装摘要请求
      final lines = messages.map((m) {
        final content = m.body.content ?? '';
        if (content.isEmpty) return '';
        final sender = m.senderType == 'agent' ? '我' : '对方';
        return '$sender: $content';
      }).where((s) => s.isNotEmpty).join('\n');

      final summaryPrompt =
          '请将以下对话内容总结为简洁的摘要，保留关键信息和上下文：\n\n$lines\n\n请用 2-3 句话总结这段对话的核心内容和进展。';

      final result = await _llmService.chat(config, [
        LLMMessage(role: 'user', content: summaryPrompt),
      ]);

      if (result.reply.isNotEmpty) {
        final oldSummary = _summaryCache[conversationId];
        if (oldSummary != null && oldSummary.isNotEmpty) {
          _summaryCache[conversationId] = '$oldSummary\n${result.reply}';
        } else {
          _summaryCache[conversationId] = result.reply;
        }
        // 持久化到本地
        await _saveSummaries();
        debugPrint('[HostingEngine] Summary generated for $conversationId');
      }
    } catch (e) {
      debugPrint('[HostingEngine] Failed to generate summary: $e');
    }
  }

  /// 组装 LLM 上下文
  List<LLMMessage> _buildContext(
    String agentPersona,
    List<Message> messages,
    String conversationId, {
    MessageRiskLevel? riskLevel,
  }) {
    final llmMessages = <LLMMessage>[];

    // System prompt
    var systemPrompt = agentPersona;
    if (systemPrompt.isEmpty) {
      systemPrompt = '你是用户的AI分身，负责替用户回复消息。请用自然、友好的语气回复，模仿用户的说话风格。';
    }
    systemPrompt +=
        '\n\n你正在替用户与对方聊天。规则：\n1. 直接回复，以用户本人的口吻说出一段话\n2. 禁止提供多个选项/风格供对方选择\n3. 禁止使用"如果你...可以..."这类模板句式\n4. 禁止暴露自己是AI或托管身份\n5. 回复要像真人发消息一样简短自然，一句话到两三句话即可\n6. 禁止替用户做任何决定（答应邀约、承诺时间、同意请求等），遇到需要决定的场景要表达"需要确认"';

    // 中风险：指示 AI 表达"需要确认"
    if (riskLevel == MessageRiskLevel.medium) {
      systemPrompt +=
          '\n\n注意：对方的消息涉及时间承诺、邀约或非紧急决定。你不要直接答应或拒绝，而是表达"需要确认"的态度。'
          '\n示例：\n- 对方："周六一起吃饭？" → 回复："周六啊，我得看看安排，回头告诉你"'
          '\n- 对方："明天有空吗？" → 回复："明天还不确定，我确认一下跟你说"'
          '\n- 对方："帮我选一个？" → 回复："这个我得想想，回头给你建议"';
    }

    // 如果有历史摘要，追加到 system prompt
    final summary = _summaryCache[conversationId];
    if (summary != null && summary.isNotEmpty) {
      systemPrompt += '\n\n以下是之前对话的摘要，供你参考上下文：\n$summary';
    }

    llmMessages.add(LLMMessage(role: 'system', content: systemPrompt));

    // 历史消息
    for (final m in messages) {
      final content = m.body.content ?? '';
      if (content.isEmpty) continue;

      if (m.senderType == 'agent') {
        llmMessages.add(LLMMessage(role: 'assistant', content: content));
      } else {
        llmMessages.add(LLMMessage(role: 'user', content: content));
      }
    }

    return llmMessages;
  }

  /// 评估消息风险等级
  /// 返回 (风险等级, 触发原因)
  (MessageRiskLevel, String) _assessRiskLevel(String content) {
    // 高风险关键词
    final highRiskPatterns = <String, String>{
      r'转账|汇款|打款|付款|收款码|借款|借钱|还钱|欠款|投资|理财': '涉及金钱交易',
      r'见面|见个面|约一下|出来吃|出来喝|约饭|约会|当面|线下|住址|你在哪|来我家': '涉及线下见面',
      r'合同|签字|签名|协议|条款|法律|律师|法院|起诉|违约|赔偿': '涉及法律合同',
      r'生病|吃药|药量|手术|住院|确诊|癌症|肿瘤|抑郁|自杀|自残': '涉及医疗健康',
    };

    for (final entry in highRiskPatterns.entries) {
      final regex = RegExp(entry.key, caseSensitive: false);
      if (regex.hasMatch(content)) {
        return (MessageRiskLevel.high, entry.value);
      }
    }

    // 中风险关键词
    final mediumRiskPatterns = <String, String>{
      r'明天|后天|周末|周六|周日|下周|几点|什么时候|有空吗|有时间吗': '涉及时间承诺',
      r'可以吗|行吗|好吗|同意吗|答应我|保证': '涉及承诺确认',
      r'决定|选择|选哪个|怎么办|帮我决定': '涉及替用户做决定',
    };

    for (final entry in mediumRiskPatterns.entries) {
      final regex = RegExp(entry.key, caseSensitive: false);
      if (regex.hasMatch(content)) {
        return (MessageRiskLevel.medium, entry.value);
      }
    }

    return (MessageRiskLevel.low, '');
  }

  /// 评估回复风险（检查 AI 是否替用户做了承诺）
  ReplyRiskAssessment _assessReplyRisk(String reply) {
    final riskyPhrases = <String>[];

    // 承诺性表达（明确答应）
    final commitmentPatterns = [
      r'好的[，,。]|没问题|可以[，,。]|行[，,。]|好吧|那就这样',
      r'我(明天|后天|周六|周日|周末|下周)',  // 时间承诺
      r'(决定|确定|肯定)(了|的)',
      r'(答应|同意|接受)(了|你)',
      r'(转|打|汇)(账|款|钱)',
    ];

    for (final pattern in commitmentPatterns) {
      final regex = RegExp(pattern, caseSensitive: false);
      if (regex.hasMatch(reply)) {
        riskyPhrases.add(regex.firstMatch(reply)!.group(0)!);
      }
    }

    // 排除"需要确认"类表达（这些不是承诺）
    final nonCommitmentPatterns = [
      r'(看看|考虑|确认|确定一下|回头|再说)',
      r'(不确定|还不确定|可能|也许)',
      r'(我得|我需要|让我)',
    ];

    bool isNonCommitment = false;
    for (final pattern in nonCommitmentPatterns) {
      final regex = RegExp(pattern, caseSensitive: false);
      if (regex.hasMatch(reply)) {
        isNonCommitment = true;
        break;
      }
    }

    // 如果包含"需要确认"类表达，即使有承诺词汇也不视为风险
    if (isNonCommitment) {
      return ReplyRiskAssessment(containsCommitment: false, riskyPhrases: []);
    }

    return ReplyRiskAssessment(
      containsCommitment: riskyPhrases.isNotEmpty,
      riskyPhrases: riskyPhrases,
    );
  }

  /// 暂停托管（触发护栏时）
  Future<void> _pauseHosting(String conversationId, Conversation conv) async {
    try {
      await _convRepo.updateHosting(
        conversationId,
        mode: 'paused',
        hostAgentId: conv.hostingAgentId,
      );
      // 更新缓存
      _convCache[conversationId] = conv.copyWith(mode: 'paused');
      debugPrint('[HostingEngine] Hosting paused for $conversationId');
    } catch (e) {
      debugPrint('[HostingEngine] Failed to pause hosting: $e');
    }
  }

  /// 恢复托管（用户跳过待确认消息时）
  Future<void> resumeHosting(String conversationId) async {
    try {
      final conv = _convCache[conversationId];
      if (conv == null) {
        debugPrint('[HostingEngine] No cached conversation for $conversationId');
        return;
      }
      
      await _convRepo.updateHosting(
        conversationId,
        mode: 'hosted',
        hostAgentId: conv.hostingAgentId,
      );
      // 更新缓存
      _convCache[conversationId] = conv.copyWith(mode: 'hosted');
      debugPrint('[HostingEngine] Hosting resumed for $conversationId');
    } catch (e) {
      debugPrint('[HostingEngine] Failed to resume hosting: $e');
    }
  }

  /// 调用 LLM（带重试机制处理 429 限流）
  Future<LLMResult?> _callLLMWithRetry(
    AIConfig config,
    List<LLMMessage> messages,
    String conversationId,
  ) async {
    const maxRetries = 3;
    const baseDelay = Duration(seconds: 2);

    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        return await _llmService.chat(config, messages);
      } catch (e) {
        final errorMsg = e.toString();
        final isRateLimit = errorMsg.contains('429') ||
            errorMsg.contains('Too Many Requests') ||
            errorMsg.contains('rate limit');

        if (isRateLimit && attempt < maxRetries - 1) {
          final delay = baseDelay * (attempt + 1);
          debugPrint(
            '[HostingEngine] Rate limited, retrying in ${delay.inSeconds}s '
            '(attempt ${attempt + 1}/$maxRetries)',
          );
          await Future.delayed(delay);
          continue;
        } else {
          debugPrint('[HostingEngine] LLM call failed: $e');
          return null;
        }
      }
    }
    return null;
  }

  /// 清除缓存（会话切换时调用）
  void clearCache(String conversationId) {
    _convCache.remove(conversationId);
    _msgCache.remove(conversationId);
  }

  /// 清除会话摘要（持久化）
  Future<void> clearSummary(String conversationId) async {
    _summaryCache.remove(conversationId);
    await _saveSummaries();
  }

  /// 刷新会话缓存
  Future<void> refreshConversation(String conversationId) async {
    _convCache.remove(conversationId);
    await _getConversation(conversationId);
  }

  /// 添加待确认消息
  void _addToPendingConfirmation({
    required String conversationId,
    required String originalMessage,
    required String draftReply,
    required MessageRiskLevel riskLevel,
    required String riskReason,
  }) {
    final confirmation = PendingConfirmation(
      id: const Uuid().v4(),
      conversationId: conversationId,
      originalMessage: originalMessage,
      draftReply: draftReply,
      riskLevel: riskLevel,
      riskReason: riskReason,
      createdAt: DateTime.now(),
    );
    _ref.read(pendingConfirmationProvider.notifier).add(confirmation);
    debugPrint('[HostingEngine] Added pending confirmation: $riskReason');
  }

  /// 批准待确认消息并发送
  Future<void> approveConfirmation(String confirmationId) async {
    final state = _ref.read(pendingConfirmationProvider);
    final confirmation = state.items.firstWhere((c) => c.id == confirmationId);

    // 通过 WebSocket 发送消息
    WebSocketManager.instance.sendAgentMessage(
      conversationId: confirmation.conversationId,
      content: confirmation.draftReply,
      agentId: null, // TODO: 从会话中获取 agentId
    );

    // 从队列中移除
    _ref.read(pendingConfirmationProvider.notifier).remove(confirmationId);
    debugPrint('[HostingEngine] Approved confirmation: $confirmationId');
  }

  /// 拒绝待确认消息
  void rejectConfirmation(String confirmationId) {
    _ref.read(pendingConfirmationProvider.notifier).remove(confirmationId);
    debugPrint('[HostingEngine] Rejected confirmation: $confirmationId');
  }

  /// 编辑待确认消息并发送
  Future<void> editAndSendConfirmation(String confirmationId, String newContent) async {
    final state = _ref.read(pendingConfirmationProvider);
    final confirmation = state.items.firstWhere((c) => c.id == confirmationId);

    // 通过 WebSocket 发送修改后的消息
    WebSocketManager.instance.sendAgentMessage(
      conversationId: confirmation.conversationId,
      content: newContent,
      agentId: null, // TODO: 从会话中获取 agentId
    );

    // 从队列中移除
    _ref.read(pendingConfirmationProvider.notifier).remove(confirmationId);
    debugPrint('[HostingEngine] Edited and sent confirmation: $confirmationId');
  }

  /// 触发接管请求
  void _triggerEscalation({
    required String conversationId,
    required EscalationType type,
    required String reason,
    String? lastPeerMessage,
    List<SuggestedReply> suggestions = const [],
    EmotionAnalysis? emotionAnalysis,
  }) {
    final escalation = EscalationState(
      conversationId: conversationId,
      type: type,
      reason: reason,
      lastPeerMessage: lastPeerMessage,
      suggestions: suggestions,
      emotionAnalysis: emotionAnalysis,
      createdAt: DateTime.now(),
    );

    _ref.read(escalationProvider.notifier).trigger(escalation);
    debugPrint('[HostingEngine] Escalation triggered: type=$type, reason=$reason');
  }

  /// 用户选择接管对话
  Future<void> takeOverEscalation() async {
    final escalation = _ref.read(escalationProvider);
    if (escalation == null) return;

    // 暂停托管，切换为人工模式
    final conv = _convCache[escalation.conversationId];
    if (conv != null) {
      await _convRepo.updateHosting(
        escalation.conversationId,
        mode: 'human',
        hostAgentId: conv.hostingAgentId,
      );
      _convCache[escalation.conversationId] = conv.copyWith(mode: 'human');
    }

    // 清除接管请求
    _ref.read(escalationProvider.notifier).clear();
    debugPrint('[HostingEngine] User took over conversation: ${escalation.conversationId}');
  }

  /// 用户选择继续让 AI 回复
  Future<void> continueEscalation() async {
    final escalation = _ref.read(escalationProvider);
    if (escalation == null) return;

    // 恢复托管模式
    final conv = _convCache[escalation.conversationId];
    if (conv != null) {
      await _convRepo.updateHosting(
        escalation.conversationId,
        mode: 'hosted',
        hostAgentId: conv.hostingAgentId,
      );
      _convCache[escalation.conversationId] = conv.copyWith(mode: 'hosted');
    }

    // 清除接管请求
    _ref.read(escalationProvider.notifier).clear();
    debugPrint('[HostingEngine] User continued AI hosting: ${escalation.conversationId}');
  }

  /// 用户选择稍后处理
  void laterEscalation() {
    final escalation = _ref.read(escalationProvider);
    if (escalation == null) return;

    // 保持暂停状态，只清除接管请求
    _ref.read(escalationProvider.notifier).clear();
    debugPrint('[HostingEngine] User chose to handle later: ${escalation.conversationId}');
  }
}

/// Hosting Engine Provider
final hostingEngineProvider = Provider<HostingEngine>((ref) {
  return HostingEngine(
    ref.watch(llmServiceProvider),
    ref.watch(conversationRepositoryProvider),
    WebSocketDispatcher.instance,
    ref.watch(apiClientProvider),
    ref,
  );
});
