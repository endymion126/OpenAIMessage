import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/message.dart';
import '../network/message_repository.dart';
import '../network/websocket_dispatcher.dart';
import '../network/websocket_manager.dart';
import '../services/message_cache_service.dart';

/// 消息列表 Provider（按会话 ID 分组）
final messagesProvider =
    StateNotifierProvider.family<MessagesNotifier, AsyncValue<List<Message>>, String>(
  (ref, conversationId) {
    return MessagesNotifier(
      conversationId,
      ref.watch(messageRepositoryProvider),
      WebSocketDispatcher.instance,
      ref.watch(messageCacheProvider),
    );
  },
);

/// 新消息回调类型
typedef NewMessageCallback = void Function(Message message);

/// 消息列表 Notifier
class MessagesNotifier extends StateNotifier<AsyncValue<List<Message>>> {
  final String conversationId;
  final MessageRepository _repository;
  final WebSocketDispatcher _dispatcher;
  final MessageCacheService _cache;
  StreamSubscription? _wsSubscription;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  NewMessageCallback? onNewMessage;

  MessagesNotifier(
    this.conversationId,
    this._repository,
    this._dispatcher,
    this._cache,
  ) : super(const AsyncValue.loading()) {
    _loadMessages();
    _subscribeToWebSocket();
  }

  /// 加载消息（优先从缓存加载，同时从服务器更新）
  Future<void> _loadMessages() async {
    // 1. 先从缓存加载
    try {
      final cachedMessages = await _cache.getMessages(conversationId, limit: 50);
      if (cachedMessages.isNotEmpty) {
        state = AsyncValue.data(cachedMessages);
      }
    } catch (e) {
      debugPrint('⚠️ 缓存加载失败: $e');
    }

    // 2. 从服务器加载最新数据
    try {
      state = const AsyncValue.loading();
      final messages = await _repository.getMessages(conversationId, limit: 50);
      
      // 保存到缓存
      await _cache.saveMessages(messages);
      
      state = AsyncValue.data(messages);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  /// 订阅 WebSocket 消息
  void _subscribeToWebSocket() {
    _wsSubscription = _dispatcher.stream.listen((event) {
      debugPrint('📩 消息状态收到 WebSocket 消息: type=${event.type}');
      
      switch (event.type) {
        case WsMessageType.message:
          // 收到新消息
          final msgConversationId = event.conversationId;
          debugPrint('📩 消息会话ID: $msgConversationId, 当前会话ID: $conversationId');
          if (msgConversationId == conversationId) {
            final newMessage = Message.fromJson(event.data);
            _addMessage(newMessage);
            debugPrint('✅ 添加新消息到列表: ${newMessage.id}');
          }
          break;
          
        case WsMessageType.messageAck:
          // 消息发送成功确认，替换临时消息
          debugPrint('✅ 收到消息确认: ${event.data['server_msg_id']}');
          _confirmMessage(
            event.data['client_msg_id'] as String?,
            event.data['server_msg_id'] as String?,
            event.data['seq'] as int?,
          );
          break;
          
        case WsMessageType.readAck:
          // 已读确认，暂时不处理
          break;
          
        case WsMessageType.pong:
                  // 心跳响应，忽略
                  break;
          
              case WsMessageType.friendRequest:
                // 好友请求，在 message_state 中不处理
                break;
          
              case WsMessageType.friendAutoAccepted:
                // 好友自动接受，在 message_state 中不处理
                break;
          
              case WsMessageType.unknown:
                debugPrint('⚠️ 未知消息类型: ${event.data}');
                break;
            }
    });
  }
  
  /// 添加新消息（去重）
  void _addMessage(Message newMessage) {
    final currentMessages = state.value ?? [];
    final exists = currentMessages.any((m) => m.id == newMessage.id);
    if (!exists) {
      // 按seq排序
      final updatedMessages = [...currentMessages, newMessage];
      updatedMessages.sort((a, b) => a.seq.compareTo(b.seq));
      state = AsyncValue.data(updatedMessages);
      
      // 保存到缓存
      _cache.saveMessage(newMessage);
      
      // 触发新消息回调（用于滚动到底部）
      if (onNewMessage != null) {
        onNewMessage!(newMessage);
      }
    }
  }
  
  /// 确认消息发送成功，替换临时消息
  void _confirmMessage(String? clientMsgId, String? serverMsgId, int? seq) {
    if (clientMsgId == null || serverMsgId == null) return;
    
    final currentMessages = state.value ?? [];
    final index = currentMessages.indexWhere((m) => m.id == clientMsgId);
    
    if (index != -1) {
      final tempMsg = currentMessages[index];
      // 替换临时消息为正式消息
      final confirmedMessage = Message(
        id: serverMsgId,
        conversationId: tempMsg.conversationId,
        seq: seq ?? tempMsg.seq,
        senderType: tempMsg.senderType,
        senderUid: tempMsg.senderUid,
        body: tempMsg.body,
        createdAt: tempMsg.createdAt,
        status: MessageStatus.sent,
      );
      
      currentMessages[index] = confirmedMessage;
      state = AsyncValue.data([...currentMessages]);
    }
  }

  /// 发送消息（通过 WebSocket）
  void sendMessage(String content, String? currentUserId) {
    final currentMessages = state.value ?? [];
    
    // 创建临时消息 ID（用于后续确认）
    final clientMsgId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    
    // 创建临时消息（设置 senderUid 用于正确显示）
    final optimisticMessage = Message(
      id: clientMsgId,  // 使用 clientMsgId 作为临时 ID
      conversationId: conversationId,
      seq: currentMessages.isNotEmpty ? currentMessages.last.seq + 1 : 1,
      senderType: 'human',
      senderUid: currentUserId,  // 设置当前用户 ID
      body: MessageBody(type: 'text', content: content),
      createdAt: DateTime.now(),
      status: MessageStatus.sending,
    );
    
    // 添加临时消息到列表末尾
    state = AsyncValue.data([...currentMessages, optimisticMessage]);
    
    // 检查 WebSocket 连接状态
    final wsStatus = WebSocketManager.instance.status;
    if (wsStatus != ConnectionStatus.connected) {
      debugPrint('⚠️ WebSocket 未连接，消息将保持发送状态直到连接恢复');
      // 不立即设置为失败，等待 WebSocket 重连后确认
      return;
    }
    
    // 发送消息（使用相同的 clientMsgId）
    WebSocketManager.instance.sendTextMessage(
      conversationId: conversationId,
      content: content,
      clientMsgId: clientMsgId,
    );
  }

  /// 发送已读回执
  void markAsRead(int lastReadSeq) {
    WebSocketManager.instance.sendReadReceipt(
      conversationId: conversationId,
      lastReadSeq: lastReadSeq,
    );
  }

  /// 加载更多消息
  Future<void> loadMore() async {
    // 防止重复请求
    if (_isLoadingMore || !_hasMore) return;
    
    final currentMessages = state.value ?? [];
    if (currentMessages.isEmpty) return;

    _isLoadingMore = true;
    
    try {
      final firstSeq = currentMessages.first.seq;
      
      // 如果第一条消息的 seq <= 1，说明已经是最早的消息了
      if (firstSeq <= 1) {
        _hasMore = false;
        return;
      }
      
      final olderMessages = await _repository.getMessages(
        conversationId,
        limit: 50,
        beforeSeq: firstSeq,
      );

      if (olderMessages.isEmpty) {
        _hasMore = false;
      } else {
        // 去重合并
        final existingIds = currentMessages.map((m) => m.id).toSet();
        final newMessages = olderMessages.where((m) => !existingIds.contains(m.id)).toList();
        
        if (newMessages.isNotEmpty) {
          final allMessages = [...newMessages, ...currentMessages];
          allMessages.sort((a, b) => a.seq.compareTo(b.seq));
          state = AsyncValue.data(allMessages);
        }
        
        if (newMessages.length < 50) {
          _hasMore = false;
        }
      }
    } finally {
      _isLoadingMore = false;
    }
  }

  /// 重试发送消息
  void retryMessage(String messageId) {
    final currentMessages = state.value ?? [];
    final index = currentMessages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    final msg = currentMessages[index];
    
    // 更新状态为发送中
    final updatedMessage = Message(
      id: msg.id,
      conversationId: msg.conversationId,
      seq: msg.seq,
      senderType: msg.senderType,
      body: msg.body,
      createdAt: msg.createdAt,
      status: MessageStatus.sending,
    );
    
    currentMessages[index] = updatedMessage;
    state = AsyncValue.data([...currentMessages]);
    
    // 重新发送
    WebSocketManager.instance.sendTextMessage(
      conversationId: conversationId,
      content: msg.body.content ?? '',
    );
  }

  /// 撤回消息
  void recallMessage(String messageId) {
    // TODO: 调用API撤回消息
    final currentMessages = state.value ?? [];
    final index = currentMessages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    // 移除消息
    currentMessages.removeAt(index);
    state = AsyncValue.data([...currentMessages]);
  }

  /// 删除消息
  void deleteMessage(String messageId) {
    // TODO: 调用API删除消息
    final currentMessages = state.value ?? [];
    final index = currentMessages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    // 移除消息
    currentMessages.removeAt(index);
    state = AsyncValue.data([...currentMessages]);
  }

  @override
  void dispose() {
    _wsSubscription?.cancel();
    super.dispose();
  }
}

/// WebSocket Manager Provider
final webSocketManagerProvider = Provider<WebSocketManager>((ref) {
  return WebSocketManager.instance;
});