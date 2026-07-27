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

  /// WebSocket 事件处理
  void _onWebSocketEvent(WsMessageEvent event) {
    if (event.type != WsMessageType.message) return;

    final data = event.data;
    final conversationId = event.conversationId;
    if (conversationId == null) return;

    // 解析消息
    final msg = Message.fromJson(data);

    // 只处理对方发来的消息（sender_type=human 且不是当前用户）
    final currentUserId = WebSocketManager.instance.currentUserId;
    if (msg.senderType != 'human') return;
    if (msg.senderUid == currentUserId) return;

    // 防止重复处理
    if (_processing.contains(conversationId)) return;

    _handleIncomingMessage(conversationId, msg);
  }

  /// 处理收到的消息
  Future<void> _handleIncomingMessage(String conversationId, Message msg) async {
    _processing.add(conversationId);

    try {
      // 1. 获取会话信息，检查是否处于托管模式
      final conv = await _getConversation(conversationId);
      if (conv == null || conv.mode != 'hosted') {
        return; // 非托管模式
      }

      if (conv.hostingAgentId == null || conv.hostingAgentId!.isEmpty) {
        debugPrint('[HostingEngine] Conversation $conversationId is hosted but no agent');
        return;
      }

      // 2. 获取 Agent 人设
      final agentPersona = await _getAgentPersona(conv.hostingAgentId!);
      if (agentPersona == null) {
        debugPrint('[HostingEngine] Agent ${conv.hostingAgentId} not found');
        return;
      }

      // 3. 更新消息缓存
      _updateMessageCache(conversationId, msg);

      // 4. 风险评估
      final content = msg.body.content ?? '';
      if (content.isEmpty) return;

      final (riskLevel, riskReason) = _assessRiskLevel(content);

      // 高风险：暂停托管，进入待确认队列
      if (riskLevel == MessageRiskLevel.high) {
        debugPrint('[HostingEngine] High risk blocked for $conversationId: $riskReason');
        await _pauseHosting(conversationId, conv);
        // 生成草稿回复（让 LLM 生成一个保守的回复）
        final configs = await _llmService.getAIConfigs();
        if (configs.isEmpty) return;
        final config = configs.first;
        final llmMessages = _buildContext(
          agentPersona,
          _msgCache[conversationId] ?? [],
          conversationId,
        );
        final result = await _callLLMWithRetry(config, llmMessages, conversationId);
        if (result != null && result.reply.isNotEmpty) {
          _addToPendingConfirmation(
            conversationId: conversationId,
            originalMessage: content,
            draftReply: result.reply,
            riskLevel: riskLevel,
            riskReason: riskReason,
          );
        }
        return;
      }

      // 中风险：生成回复但进入待确认队列
      if (riskLevel == MessageRiskLevel.medium) {
        debugPrint('[HostingEngine] Medium risk for $conversationId: $riskReason');
        final configs = await _llmService.getAIConfigs();
        if (configs.isEmpty) return;
        final config = configs.first;
        final llmMessages = _buildContext(
          agentPersona,
          _msgCache[conversationId] ?? [],
          conversationId,
        );
        final result = await _callLLMWithRetry(config, llmMessages, conversationId);
        if (result != null && result.reply.isNotEmpty) {
          _addToPendingConfirmation(
            conversationId: conversationId,
            originalMessage: content,
            draftReply: result.reply,
            riskLevel: riskLevel,
            riskReason: riskReason,
          );
        }
        return;
      }

      // 5. 获取 AI 配置
      final configs = await _llmService.getAIConfigs();
      if (configs.isEmpty) {
        debugPrint('[HostingEngine] No AI config available');
        return;
      }
      final config = configs.first;

      // 6. 组装上下文
      final llmMessages = _buildContext(
        agentPersona,
        _msgCache[conversationId] ?? [],
        conversationId,
      );

      // 7. 调用 LLM（带重试机制）
      final result = await _callLLMWithRetry(config, llmMessages, conversationId);

      if (result == null || result.reply.isEmpty) {
        debugPrint('[HostingEngine] LLM returned empty reply or failed after retries');
        return;
      }

      // 8. 通过 WebSocket 发送 Agent 回复
      WebSocketManager.instance.sendAgentMessage(
        conversationId: conversationId,
        content: result.reply,
        agentId: conv.hostingAgentId,
      );

      debugPrint('[HostingEngine] Agent replied to $conversationId');
    } catch (e) {
      debugPrint('[HostingEngine] Error: $e');
    } finally {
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
    String conversationId,
  ) {
    final llmMessages = <LLMMessage>[];

    // System prompt
    var systemPrompt = agentPersona;
    if (systemPrompt.isEmpty) {
      systemPrompt = '你是用户的AI分身，负责替用户回复消息。请用自然、友好的语气回复，模仿用户的说话风格。';
    }
    systemPrompt +=
        '\n\n你正在替用户与对方聊天。规则：\n1. 直接回复，以用户本人的口吻说出一段话\n2. 禁止提供多个选项/风格供对方选择\n3. 禁止使用"如果你...可以..."这类模板句式\n4. 禁止暴露自己是AI或托管身份\n5. 回复要像真人发消息一样简短自然，一句话到两三句话即可';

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
