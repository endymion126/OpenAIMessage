import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:photo_view/photo_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';

import '../../../shared/widgets/components.dart';
import '../../../shared/theme/app_theme.dart' hide AppColors;
import '../../../core/state/message_state.dart';
import '../../../core/state/conversation_state.dart';
import '../../../core/state/auth_state.dart';
import '../../../core/models/message.dart';
import '../../../core/models/conversation.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/conversation_repository.dart';
import '../../../core/network/websocket_manager.dart';
import '../../../core/providers/dio_provider.dart';
import '../../../core/services/audio_recorder_service.dart';
import '../../../core/services/hosting_engine.dart';
import '../../../core/services/ai_suggest_service.dart';
import '../widgets/message_bubble.dart';
import '../widgets/pending_confirmation_banner.dart';
import '../widgets/hosting_summary_banner.dart';
import '../widgets/ai_suggestion_panel.dart';
import '../widgets/topic_inspiration_bar.dart';
import '../widgets/escalation_banner.dart';

/// 聊天页面
class ChatPage extends ConsumerStatefulWidget {
  final String conversationId;
  
  const ChatPage({super.key, required this.conversationId});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> with WidgetsBindingObserver {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoadingMore = false;
  bool _initialScrollDone = false;
  double _lastKeyboardHeight = 0;
  
  // 录音相关状态
  bool _isVoiceMode = false;
  bool _isRecording = false;
  bool _willCancel = false;
  String? _currentRecordingPath;
  Timer? _recordingTimer;
  int _recordingDuration = 0;
  
  // AI 建议相关状态
  AISuggestResponse? _aiSuggestion;
  bool _isLoadingSuggestion = false;
  List<AISuggestTopic> _topics = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupScrollListener();
    
    // 设置新消息回调（收到新消息时滚动到底部）
    Future.microtask(() {
      ref.read(messagesProvider(widget.conversationId).notifier).onNewMessage = (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottom();
          _requestAISuggestion(); // 收到新消息时请求 AI 建议
        });
      };
    });
    
    // 标记已读并清除未读计数
    Future.microtask(() async {
      final messages = ref.read(messagesProvider(widget.conversationId)).value;
      if (messages != null && messages.isNotEmpty) {
        final lastSeq = messages.last.seq;
        // 发送已读回执到服务器
        ref.read(messagesProvider(widget.conversationId).notifier).markAsRead(lastSeq);
        // 清除本地会话列表的未读计数
        ref.read(conversationListProvider.notifier).clearUnread(widget.conversationId);
      }
    });
    
    // 主动生成会话摘要（如果有足够消息）
    Future.microtask(() async {
      final engine = ref.read(hostingEngineProvider);
      await engine.generateSummaryIfNeeded(widget.conversationId);
    });
    
    // 初始加载话题（通过 LLM 生成）
    Future.microtask(() {
      _requestAISuggestion();
    });
  }
  
  /// 请求 AI 建议
  Future<void> _requestAISuggestion() async {
    final messages = ref.read(messagesProvider(widget.conversationId)).value;
    if (messages == null || messages.isEmpty) return;
    
    // 获取最后一条对方消息
    final authState = ref.read(authStateProvider);
    final currentUserId = authState is AuthAuthenticated ? authState.user.id : null;
    
    final lastPeerMessage = messages.lastWhere(
      (m) => m.senderUid != currentUserId,
      orElse: () => messages.last,
    );
    
    if (lastPeerMessage.body.content == null || lastPeerMessage.body.content!.isEmpty) return;
    
    setState(() {
      _isLoadingSuggestion = true;
    });
    
    try {
      final aiSuggestService = ref.read(aiSuggestServiceProvider);
      final suggestion = await aiSuggestService.getSuggestion(
        lastMessage: lastPeerMessage.body.content!,
        history: messages.take(10).toList(),
      );
      
      setState(() {
        _aiSuggestion = suggestion;
        _topics = suggestion.topics;
        _isLoadingSuggestion = false;
      });
    } catch (e) {
      debugPrint('❌ 获取 AI 建议失败: $e');
      setState(() {
        _isLoadingSuggestion = false;
      });
    }
  }
  
  /// 应用 AI 建议到输入框
  void _applySuggestion() {
    if (_aiSuggestion != null) {
      _messageController.text = _aiSuggestion!.suggestion;
      setState(() {
        _aiSuggestion = null;
      });
    }
  }
  
  /// 刷新 AI 建议
  void _refreshSuggestion() {
    _requestAISuggestion();
  }
  
  /// 关闭 AI 建议
  void _dismissSuggestion() {
    setState(() {
      _aiSuggestion = null;
    });
  }
  
  /// 点击话题
  void _onTopicTap(String topic) {
    _messageController.text = topic;
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    // 键盘高度变化时滚动到底部
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    if (keyboardHeight > 0 && keyboardHeight != _lastKeyboardHeight) {
      _lastKeyboardHeight = keyboardHeight;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    }
  }
  
  /// 滚动到底部
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }
  
  /// 首次进入时滚动到底部
  void _scrollToBottomImmediate() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      // 滚动到顶部时加载更多历史消息
      if (_scrollController.position.pixels <= 100) {
        if (!_isLoadingMore) {
          _loadMoreMessages();
        }
      }
    });
  }

  Future<void> _loadMoreMessages() async {
    _isLoadingMore = true;
    await ref.read(messagesProvider(widget.conversationId).notifier).loadMore();
    _isLoadingMore = false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(messagesProvider(widget.conversationId));
    final authState = ref.watch(authStateProvider);
    final currentUserId = authState is AuthAuthenticated ? authState.user.id : null;

    // 消息加载完成后滚动到底部
    messagesAsync.whenData((messages) {
      if (messages.isNotEmpty && !_initialScrollDone) {
        _initialScrollDone = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottomImmediate();
        });
      }
    });

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            _buildNavbar(context),
            PendingConfirmationBanner(conversationId: widget.conversationId),
            HostingSummaryBanner(conversationId: widget.conversationId),
            Expanded(
              child: messagesAsync.when(
                data: (messages) => _buildMessageList(messages, currentUserId),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Center(child: Text('Error: $err')),
              ),
            ),
            // 接管请求横幅
            EscalationBanner(conversationId: widget.conversationId),
            // AI 建议面板
            if (_aiSuggestion != null || _isLoadingSuggestion)
              AISuggestionPanel(
                suggestion: _aiSuggestion,
                isLoading: _isLoadingSuggestion,
                onApply: _applySuggestion,
                onRefresh: _refreshSuggestion,
                onDismiss: _dismissSuggestion,
              ),
            // 话题灵感条
            TopicInspirationBar(
              topics: _topics,
              onTopicTap: _onTopicTap,
            ),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildNavbar(BuildContext context) {
    // 从会话列表中获取当前会话的托管状态
    final convState = ref.watch(conversationListProvider);
    final conv = convState.conversations
        .where((c) => c.id == widget.conversationId)
        .firstOrNull;

    final isHosted = conv?.isHosted ?? false;
    final isPaused = conv?.needsTakeover ?? false;

    // 根据托管状态显示不同文本和颜色
    String hostingLabel;
    Color hostingColor;
    String statusText;

    if (isHosted) {
      hostingLabel = '托管中';
      hostingColor = const Color(0xFF4CAF50); // 绿色
      statusText = 'AI 托管中';
    } else if (isPaused) {
      hostingLabel = '已暂停';
      hostingColor = const Color(0xFFE88B6B); // 珊瑚红
      statusText = '托管已暂停';
    } else {
      hostingLabel = '开启托管';
      hostingColor = const Color(0xFFD4944A); // 琥珀色
      statusText = '本人模式中';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line, width: 1)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              print('🔙 返回按钮被点击');
              // 使用 GoRouter 返回上一页
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                print('⚠️ 无法pop，使用GoRouter返回首页');
                context.go('/home');
              }
            },
            child: const Icon(Icons.chevron_left, color: AppColors.warmInk, size: 24),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('聊天', style: TextStyle(
                  fontFamily: 'NotoSerifSC',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppColors.warmInk,
                )),
                const SizedBox(height: 2),
                Text(statusText, style: TextStyle(fontSize: 12, color: AppColors.ink3)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showHostingDialog(context, conv),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: hostingColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(hostingLabel, style: TextStyle(
                fontSize: 12,
                color: hostingColor,
                fontWeight: FontWeight.w500,
              )),
            ),
          ),
          const SizedBox(width: 9),
          GestureDetector(
            onTap: () => _showGroupOptions(context),
            child: const Icon(Icons.more_horiz, color: AppColors.warmInk, size: 20),
          ),
        ],
      ),
    );
  }

  /// 显示托管设置对话框
  void _showHostingDialog(BuildContext context, Conversation? conv) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _HostingSheet(
        conversationId: widget.conversationId,
        currentMode: conv?.mode ?? 'human',
        currentAgentId: conv?.hostingAgentId,
      ),
    );
  }

  Widget _buildMessageList(List<Message> messages, String? currentUserId) {
    if (messages.isEmpty) {
      return const Center(child: Text('暂无消息', style: TextStyle(color: AppColors.ink3)));
    }

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(), // 点击收起键盘
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        itemCount: messages.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        // 加载更多指示器
        if (index == messages.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        final msg = messages[index];
        
        return MessageBubble(
          message: msg,
          currentUserId: currentUserId,
          isGroup: _isGroup(),  // 新增：判断是否是群聊
          onRetry: msg.status == MessageStatus.failed 
              ? () => _retryMessage(msg) 
              : null,
          onTap: msg.body.type == 'image' && msg.body.url != null
              ? () => _showImagePreview(context, msg.body.url!)
              : null,
          onLongPress: () => _showMessageOptions(context, msg),
        );
      },
      ),
    );
  }
  
  /// 判断是否是群聊
  bool _isGroup() {
    final conversationState = ref.read(conversationListProvider);
    final conversations = conversationState.conversations;
    final conv = conversations.where((c) => c.id == widget.conversationId).firstOrNull;
    
    debugPrint('🔍 判断是否群聊: conversationId=${widget.conversationId}');
    debugPrint('🔍 会话类型: ${conv?.type}');
    debugPrint('🔍 会话总数: ${conversations.length}');
    
    return conv?.type == 'group';
  }

  void _retryMessage(Message msg) {
    // 重新发送消息
    ref.read(messagesProvider(widget.conversationId).notifier).retryMessage(msg.id);
  }

  /// 显示图片预览
  void _showImagePreview(BuildContext context, String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: PhotoView(
            imageProvider: CachedNetworkImageProvider(url),
          ),
        ),
      ),
    );
  }

  void _showMessageOptions(BuildContext context, Message msg) {
    final authState = ref.read(authStateProvider);
    final currentUserId = authState is AuthAuthenticated ? authState.user.id : null;
    
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('复制'),
              onTap: () {
                Navigator.pop(context);
                // 复制到剪贴板
              },
            ),
            if (msg.isMe(currentUserId) && DateTime.now().difference(msg.createdAt).inMinutes < 2)
              ListTile(
                leading: const Icon(Icons.undo, color: AppColors.cinnabar),
                title: const Text('撤回', style: TextStyle(color: AppColors.cinnabar)),
                onTap: () {
                  Navigator.pop(context);
                  _recallMessage(msg);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.cinnabar),
              title: const Text('删除', style: TextStyle(color: AppColors.cinnabar)),
              onTap: () {
                Navigator.pop(context);
                _deleteMessage(msg);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _recallMessage(Message msg) {
    ref.read(messagesProvider(widget.conversationId).notifier).recallMessage(msg.id);
  }

  void _deleteMessage(Message msg) {
    ref.read(messagesProvider(widget.conversationId).notifier).deleteMessage(msg.id);
  }

  void _showGroupOptions(BuildContext context) async {
    // 获取会话信息判断是否是群聊
    final conversationState = ref.read(conversationListProvider);
    final conversation = conversationState.conversations.firstWhere(
      (c) => c.id == widget.conversationId,
      orElse: () => throw Exception('会话不存在'),
    );

    final isGroup = conversation.type == 'group';
    final authState = ref.read(authStateProvider);
    final currentUserId = authState is AuthAuthenticated ? authState.user.id : '';
    final isOwner = conversation.ownerId == currentUserId;

    final result = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isGroup) ...[
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('群聊设置'),
                onTap: () async {
                  final updated = await context.push<bool>('/group/${widget.conversationId}/settings?name=${conversation.name ?? ''}&isOwner=$isOwner');
                  Navigator.pop(context, updated);
                },
              ),
              if (isOwner)
                ListTile(
                  leading: const Icon(Icons.person_add),
                  title: const Text('添加成员'),
                  onTap: () {
                    Navigator.pop(context);
                    _showAddMembersDialog(context);
                  },
                ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.info),
                title: const Text('查看资料'),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
            ],
          ],
        ),
      ),
    );

    // 如果群聊设置更新成功，刷新会话列表
    if (result == true) {
      ref.read(conversationListProvider.notifier).load(refresh: true);
    }
  }

  void _showAddMembersDialog(BuildContext context) {
    context.push('/group/${widget.conversationId}/members/add');
  }

  Widget _buildTopicBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      decoration: const BoxDecoration(
        color: AppColors.paper2,
        border: Border(top: BorderSide(color: AppColors.line, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AISeal.gold(size: 18, text: '题'),
              const SizedBox(width: 7),
              const Text('话题灵感', style: TextStyle(
                fontSize: 11.5,
                color: AppColors.gold,
                fontWeight: FontWeight.w500,
              )),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 65,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                TopicCard(title: '周末计划', subtitle: '聊聊周末做什么', onTap: () {}),
                const SizedBox(width: 8),
                TopicCard(title: '最近趣事', subtitle: '分享生活中的趣事', onTap: () {}),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
      decoration: const BoxDecoration(color: AppColors.paper2),
      child: Row(
        children: [
          // 加号按钮（多媒体功能）
          _buildAddButton(),
          const SizedBox(width: 10),
          // 语音/文字切换按钮
          GestureDetector(
            onTap: () => setState(() => _isVoiceMode = !_isVoiceMode),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                _isVoiceMode ? Icons.keyboard : Icons.mic,
                color: AppColors.warmInk,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 10),
          // 语音模式：长按录音按钮；文字模式：输入框
          _isVoiceMode ? _buildVoiceRecordButton() : Expanded(child: _buildTextInput()),
          const SizedBox(width: 10),
          // 发送按钮（仅文字模式显示）
          if (!_isVoiceMode)
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.cinnabar, AppColors.persimmon],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.send, color: Color(0xFFFFF8F0), size: 17),
              ),
            ),
        ],
      ),
    );
  }
  
  /// 文本输入框
  Widget _buildTextInput() {
    return TextField(
      controller: _messageController,
      decoration: InputDecoration(
        hintText: '说点什么…',
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      ),
    );
  }
  
  /// 语音录音按钮
  Widget _buildVoiceRecordButton() {
    return Expanded(
      child: GestureDetector(
        onLongPressStart: _startRecording,
        onLongPressEnd: _stopRecording,
        onLongPressMoveUpdate: _onRecordingMove,
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: _isRecording ? AppColors.cinnabar : AppColors.card,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            _isRecording 
                ? (_willCancel ? '松开取消' : '松开发送')
                : '按住说话',
            style: TextStyle(
              color: _isRecording ? Colors.white : AppColors.warmInk,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
  
  /// 加号按钮（多媒体功能）
  Widget _buildAddButton() {
    return GestureDetector(
      onTap: _showMediaMenu,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.add, color: AppColors.warmInk, size: 22),
      ),
    );
  }
  
  /// 显示多媒体菜单
  void _showMediaMenu() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('拍照'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('从相册选择图片'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('录制视频'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendVideo(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.video_library),
              title: const Text('从相册选择视频'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendVideo(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoundButton(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(icon, color: AppColors.warmInk, size: 19),
    );
  }

  void _sendMessage() {
      final content = _messageController.text.trim();
      if (content.isEmpty) return;

      final authState = ref.read(authStateProvider);
      final currentUserId = authState is AuthAuthenticated ? authState.user.id : null;
    
      ref.read(messagesProvider(widget.conversationId).notifier).sendMessage(content, currentUserId);
      _messageController.clear();
  }
  
  /// 选择并发送视频
  Future<void> _pickAndSendVideo(ImageSource source) async {
    try {
      debugPrint('🎥 开始选择视频: $source');
      
      // 1. 选择视频
      final picker = ImagePicker();
      final XFile? video = await picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 5), // 限制5分钟
      );
      
      if (video == null) {
        debugPrint('⚠️ 用户取消选择视频');
        return;
      }
      
      debugPrint('🎥 视频选择成功: ${video.path}');
      
      // 2. 显示上传进度
      // TODO: 添加上传进度指示器
      
      // 3. 上传视频到服务器
      final authState = ref.read(authStateProvider);
      final token = authState is AuthAuthenticated ? authState.accessToken : null;
      
      if (token == null) {
        debugPrint('❌ 未找到认证 token');
        return;
      }
      
      final dio = ref.read(dioProvider);
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(video.path),
        'type': 'video',
        'conversation_id': widget.conversationId,
      });
      
      final response = await dio.post(
        '/v1/upload',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      
      if (response.statusCode != 200) {
        debugPrint('❌ 视频上传失败: ${response.statusCode}');
        return;
      }
      
      final data = response.data;
      final videoUrl = data['url'] as String;
      final thumbnail = data['thumbnail'] as String?;
      final metadata = data['metadata'] as Map<String, dynamic>?;
      
      debugPrint('✅ 视频上传成功: $videoUrl');
      
      // 4. 发送视频消息
      final currentUserId = authState is AuthAuthenticated ? authState.user.id : null;
      
      // 创建视频消息
      final clientMsgId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final currentMessages = ref.read(messagesProvider(widget.conversationId)).value ?? [];
      
      final optimisticMessage = Message(
        id: clientMsgId,
        conversationId: widget.conversationId,
        seq: currentMessages.isNotEmpty ? currentMessages.last.seq + 1 : 1,
        senderType: 'human',
        senderUid: currentUserId,
        body: MessageBody(
          type: 'video',
          content: null,
          url: videoUrl,
          thumbnail: thumbnail,
          metadata: metadata,
        ),
        createdAt: DateTime.now(),
        status: MessageStatus.sending,
      );
      
      // 添加临时消息
      ref.read(messagesProvider(widget.conversationId).notifier).addOptimisticMessage(optimisticMessage);
      
      // 发送 WebSocket 消息
      WebSocketManager.instance.sendVideoMessage(
        conversationId: widget.conversationId,
        videoUrl: videoUrl,
        thumbnail: thumbnail,
        metadata: metadata,
        clientMsgId: clientMsgId,
      );
      
    } catch (e) {
      debugPrint('❌ 视频处理失败: $e');
      // TODO: 显示错误提示
    }
  }
  
  /// 开始录音
  Future<void> _startRecording(LongPressStartDetails details) async {
    debugPrint('🎤 开始录音');
    
    final path = await AudioRecorderService.instance.startRecording();
    if (path == null) {
      debugPrint('❌ 录音启动失败');
      return;
    }
    
    setState(() {
      _isRecording = true;
      _willCancel = false;
      _currentRecordingPath = path;
      _recordingDuration = 0;
    });
    
    // 启动计时器
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _recordingDuration++;
      });
      
      // 最长60秒
      if (_recordingDuration >= 60) {
        _stopRecording(LongPressEndDetails());
      }
    });
  }
  
  /// 停止录音
  Future<void> _stopRecording(LongPressEndDetails details) async {
    if (!_isRecording) return;
    
    debugPrint('🎤 停止录音');
    
    _recordingTimer?.cancel();
    _recordingTimer = null;
    
    final path = await AudioRecorderService.instance.stopRecording();
    setState(() {
      _isRecording = false;
    });
    
    // 如果要取消，直接返回
    if (_willCancel) {
      debugPrint('🗑️ 取消发送录音');
      setState(() {
        _willCancel = false;
      });
      return;
    }
    
    // 录音时长小于1秒，不发送
    if (_recordingDuration < 1) {
      debugPrint('⚠️ 录音时长过短');
      return;
    }
    
    if (path != null) {
      debugPrint('✅ 录音完成: $path, 时长: ${_recordingDuration}秒');
      await _uploadAndSendAudio(path, _recordingDuration);
    }
  }
  
  /// 录音移动检测（上滑取消）
  void _onRecordingMove(LongPressMoveUpdateDetails details) {
    // 上滑超过100像素取消
    final willCancel = details.localOffsetFromOrigin.dy < -100;
    if (willCancel != _willCancel) {
      setState(() {
        _willCancel = willCancel;
      });
    }
  }
  
  /// 上传并发送音频消息
  Future<void> _uploadAndSendAudio(String path, int duration) async {
    try {
      debugPrint('📤 开始上传音频: $path');
      
      final authState = ref.read(authStateProvider);
      final token = authState is AuthAuthenticated ? authState.accessToken : null;
      
      if (token == null) {
        debugPrint('❌ 未找到认证 token');
        return;
      }
      
      final dio = ref.read(dioProvider);
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(path),
        'type': 'audio',
        'conversation_id': widget.conversationId,
      });
      
      final response = await dio.post(
        '/v1/upload',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      
      if (response.statusCode != 200) {
        debugPrint('❌ 音频上传失败: ${response.statusCode}');
        return;
      }
      
      final data = response.data;
      final audioUrl = data['url'] as String;
      
      debugPrint('✅ 音频上传成功: $audioUrl');
      
      // 发送音频消息
      final currentUserId = authState is AuthAuthenticated ? authState.user.id : null;
      final clientMsgId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final currentMessages = ref.read(messagesProvider(widget.conversationId)).value ?? [];
      
      final optimisticMessage = Message(
        id: clientMsgId,
        conversationId: widget.conversationId,
        seq: currentMessages.isNotEmpty ? currentMessages.last.seq + 1 : 1,
        senderType: 'human',
        senderUid: currentUserId,
        body: MessageBody(
          type: 'audio',
          content: null,
          url: audioUrl,
          metadata: {
            'duration': duration,
          },
        ),
        createdAt: DateTime.now(),
        status: MessageStatus.sending,
      );
      
      ref.read(messagesProvider(widget.conversationId).notifier).addOptimisticMessage(optimisticMessage);
      
      WebSocketManager.instance.sendAudioMessage(
        conversationId: widget.conversationId,
        audioUrl: audioUrl,
        duration: duration,
        clientMsgId: clientMsgId,
      );
      
    } catch (e) {
      debugPrint('❌ 音频上传失败: $e');
    }
  }
  
  /// 显示图片选择器
  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('从相册选择'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('拍照'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }
  
  /// 选择并发送图片
  Future<void> _pickAndSendImage(ImageSource source) async {
    try {
      debugPrint('📷 开始选择图片: $source');
      
      // 1. 选择图片
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      
      if (image == null) {
        debugPrint('⚠️ 用户取消选择图片');
        return;
      }
      
      debugPrint('📷 图片选择成功: ${image.path}');
      
      // 2. 显示上传进度
      // TODO: 添加上传进度指示器
      
      // 3. 上传图片到服务器
      final authState = ref.read(authStateProvider);
      final token = authState is AuthAuthenticated ? authState.accessToken : null;
      
      if (token == null) {
        debugPrint('❌ 未找到认证 token');
        return;
      }
      
      final dio = ref.read(dioProvider);
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(image.path),
        'type': 'image',
        'conversation_id': widget.conversationId,
      });
      
      final response = await dio.post(
        '/v1/upload',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      
      if (response.statusCode != 200) {
        debugPrint('❌ 图片上传失败: ${response.statusCode}');
        return;
      }
      
      final data = response.data;
      final imageUrl = data['url'] as String;
      final thumbnail = data['thumbnail'] as String?;
      final metadata = data['metadata'] as Map<String, dynamic>?;
      
      debugPrint('✅ 图片上传成功: $imageUrl');
      
      // 4. 发送图片消息
      final currentUserId = authState is AuthAuthenticated ? authState.user.id : null;
      
      // 创建图片消息
      final clientMsgId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final currentMessages = ref.read(messagesProvider(widget.conversationId)).value ?? [];
      
      final optimisticMessage = Message(
        id: clientMsgId,
        conversationId: widget.conversationId,
        seq: currentMessages.isNotEmpty ? currentMessages.last.seq + 1 : 1,
        senderType: 'human',
        senderUid: currentUserId,
        body: MessageBody(
          type: 'image',
          content: null,
          url: imageUrl,
          thumbnail: thumbnail,
          metadata: metadata,
        ),
        createdAt: DateTime.now(),
        status: MessageStatus.sending,
      );
      
      // 添加临时消息
      ref.read(messagesProvider(widget.conversationId).notifier).addOptimisticMessage(optimisticMessage);
      
      // 发送 WebSocket 消息
      WebSocketManager.instance.sendImageMessage(
        conversationId: widget.conversationId,
        imageUrl: imageUrl,
        thumbnail: thumbnail,
        metadata: metadata,
        clientMsgId: clientMsgId,
      );
      
    } catch (e) {
      debugPrint('❌ 图片处理失败: $e');
      // TODO: 显示错误提示
    }
  }
}

/// 托管设置底部弹窗
class _HostingSheet extends ConsumerStatefulWidget {
  final String conversationId;
  final String currentMode;
  final String? currentAgentId;

  const _HostingSheet({
    required this.conversationId,
    required this.currentMode,
    this.currentAgentId,
  });

  @override
  ConsumerState<_HostingSheet> createState() => _HostingSheetState();
}

class _HostingSheetState extends ConsumerState<_HostingSheet> {
  List<Map<String, dynamic>> _agents = [];
  String? _selectedAgentId;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedAgentId = widget.currentAgentId;
    _loadAgents();
  }

  Future<void> _loadAgents() async {
    try {
      final dio = ref.read(apiClientProvider);
      final response = await dio.get('/v1/agents');
      final data = response.data['data'] as List? ?? [];
      setState(() {
        _agents = List<Map<String, dynamic>>.from(data);
        // 如果当前有选中的 agent，保持选中
        if (_selectedAgentId == null && _agents.isNotEmpty) {
          _selectedAgentId = _agents.first['id'] as String?;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载分身失败: $e')),
        );
      }
    }
  }

  Future<void> _setMode(String mode, {String? agentId}) async {
    setState(() => _isSaving = true);
    try {
      final repo = ref.read(conversationRepositoryProvider);
      await repo.updateHosting(
        widget.conversationId,
        mode: mode,
        hostAgentId: agentId,
      );

      // 更新本地会话状态
      ref.read(conversationListProvider.notifier).updateHosting(
        widget.conversationId,
        mode,
        agentId,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(
            mode == 'hosted' ? '已开启 AI 托管' :
            mode == 'paused' ? '托管已暂停' : '已切换为本人模式',
          )),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题
          const Text('托管设置', style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          )),
          const SizedBox(height: 8),
          const Text(
            '选择一个 AI 分身替你回复消息',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 20),

          // 分身列表
          if (_isLoading)
            const Center(child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ))
          else if (_agents.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('暂无分身，请先创建一个分身'),
            )
          else
            ..._agents.map((agent) => RadioListTile<String>(
              value: agent['id'] as String,
              groupValue: _selectedAgentId,
              title: Text(agent['name'] as String? ?? '未命名分身'),
              subtitle: Text(
                agent['default_autonomy'] as String? ?? 'L2',
                style: const TextStyle(fontSize: 12),
              ),
              onChanged: (value) {
                setState(() => _selectedAgentId = value);
              },
            )),

          const SizedBox(height: 20),

          // 操作按钮
          Row(
            children: [
              // 关闭托管
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSaving ? null : () => _setMode('human'),
                  child: const Text('本人回复'),
                ),
              ),
              const SizedBox(width: 12),
              // 开启托管
              Expanded(
                child: ElevatedButton(
                  onPressed: _isSaving || _selectedAgentId == null
                      ? null
                      : () => _setMode('hosted', agentId: _selectedAgentId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE88B6B),
                    foregroundColor: Colors.white,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('开启托管'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}