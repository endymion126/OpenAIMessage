import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../models/conversation.dart';
import '../network/conversation_repository.dart';
import '../network/websocket_dispatcher.dart';

part 'conversation_state.freezed.dart';

/// 会话列表状态
@freezed
class ConversationListState with _$ConversationListState {
  const factory ConversationListState({
    @Default([]) List<Conversation> conversations,
    @Default(false) bool isLoading,
    @Default(false) bool hasMore,
    String? error,
  }) = _ConversationListState;
}

/// 会话列表 Notifier
class ConversationListNotifier extends StateNotifier<ConversationListState> {
  final ConversationRepository _repository;
  final Ref _ref;
  int _offset = 0;
  static const int _pageSize = 20;
  StreamSubscription? _wsSubscription;

  ConversationListNotifier(this._repository, this._ref)
      : super(const ConversationListState()) {
    _listenToWebSocket();
  }
  
  /// 监听 WebSocket 消息
  void _listenToWebSocket() {
    _wsSubscription = WebSocketDispatcher.instance.stream.listen((event) {
      if (event.type == WsMessageType.message) {
        final conversationId = event.conversationId;
        final content = event.data['body']?['content'] as String?;
        
        if (conversationId != null) {
          updateLastMessage(
            conversationId,
            content ?? '[新消息]',
            DateTime.now(),
          );
        }
      }
    });
  }
  
  @override
  void dispose() {
    _wsSubscription?.cancel();
    super.dispose();
  }

  /// 加载会话列表
    Future<void> load({bool refresh = false}) async {
      if (state.isLoading) return;

      if (refresh) {
        _offset = 0;
        state = const ConversationListState(isLoading: true);
      } else {
        state = state.copyWith(isLoading: true, error: null);
      }

      try {
        print('📱 开始加载会话列表，offset=$_offset');
        final conversations = await _repository.getConversations(
          limit: _pageSize,
          offset: _offset,
        );
        print('📱 会话列表加载成功: ${conversations.length}个会话');

        final newList = refresh
            ? conversations
            : [...state.conversations, ...conversations];

        // 只有在获取到数据时才增加offset
        if (conversations.isNotEmpty) {
          _offset += conversations.length;
        }

        state = ConversationListState(
          conversations: newList,
          isLoading: false,
          hasMore: conversations.length == _pageSize,
        );
      } catch (e) {
        print('📱 会话列表加载失败: $e');
        state = state.copyWith(
          isLoading: false,
          error: e.toString(),
        );
      }
    }

  /// 刷新
  Future<void> refresh() => load(refresh: true);

  /// 加载更多
  Future<void> loadMore() {
    if (!state.hasMore || state.isLoading) return Future.value();
    return load();
  }

  /// 更新会话（置顶、免打扰等）
  Future<void> updateConversation(String conversationId, Map<String, dynamic> updates) async {
    try {
      await _repository.updateConversation(conversationId, updates);
      
      // 更新本地状态
      final conversations = state.conversations.map((c) {
        if (c.id == conversationId) {
          return c.copyWith(
            isPinned: updates['pinned'] ?? c.isPinned,
            isMuted: updates['muted'] ?? c.isMuted,
          );
        }
        return c;
      }).toList();
      
      // 重新排序（置顶的在前面）
      conversations.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        return 0;
      });
      
      state = state.copyWith(conversations: conversations);
    } catch (e) {
      print('更新会话失败: $e');
      rethrow;
    }
  }

  /// 删除会话
  Future<void> deleteConversation(String conversationId) async {
    try {
      await _repository.deleteConversation(conversationId);
      
      // 从本地状态移除
      final conversations = state.conversations.where((c) => c.id != conversationId).toList();
      state = state.copyWith(conversations: conversations);
    } catch (e) {
      print('删除会话失败: $e');
      rethrow;
    }
  }

  /// 清除未读计数
  void clearUnread(String conversationId) {
    final conversations = state.conversations.map((c) {
      if (c.id == conversationId && c.unreadCount > 0) {
        return c.copyWith(unreadCount: 0);
      }
      return c;
    }).toList();
    
    state = state.copyWith(conversations: conversations);
  }

  /// 更新会话托管状态
  void updateHosting(String conversationId, String mode, String? hostAgentId) {
    final conversations = state.conversations.map((c) {
      if (c.id == conversationId) {
        return c.copyWith(mode: mode, hostingAgentId: hostAgentId);
      }
      return c;
    }).toList();
    state = state.copyWith(conversations: conversations);
  }

  /// 更新会话最后消息和未读计数
  void updateLastMessage(String conversationId, String lastMessage, DateTime lastMessageTime, {bool incrementUnread = true}) {
    // 检查会话是否存在
    final exists = state.conversations.any((c) => c.id == conversationId);
    
    if (!exists) {
      // 会话不存在，从后端获取并添加
      _fetchAndAddConversation(conversationId, lastMessage, lastMessageTime, incrementUnread: incrementUnread);
      return;
    }
    
    // 更新已存在的会话
    final conversations = state.conversations.map((c) {
      if (c.id == conversationId) {
        return c.copyWith(
          lastMessage: lastMessage,
          lastMessageTime: lastMessageTime,
          unreadCount: incrementUnread ? c.unreadCount + 1 : c.unreadCount,
        );
      }
      return c;
    }).toList();
    
    // 按最新消息时间排序，置顶会话保持在前
    conversations.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;
      final aTime = a.lastMessageTime ?? a.updatedAt ?? DateTime(1970);
      final bTime = b.lastMessageTime ?? b.updatedAt ?? DateTime(1970);
      return bTime.compareTo(aTime);
    });
    
    state = state.copyWith(conversations: conversations);
  }
  
  /// 从后端获取会话并添加到列表
  Future<void> _fetchAndAddConversation(String conversationId, String lastMessage, DateTime lastMessageTime, {bool incrementUnread = true}) async {
    try {
      print('📥 获取新会话: $conversationId');
      
      // 从后端获取会话详情
      final conversation = await _repository.getConversation(conversationId);
      
      // 更新最后消息和未读数
      final updatedConversation = conversation.copyWith(
        lastMessage: lastMessage,
        lastMessageTime: lastMessageTime,
        unreadCount: incrementUnread ? conversation.unreadCount + 1 : conversation.unreadCount,
      );
      
      // 添加到列表
      final conversations = [updatedConversation, ...state.conversations];
      
      // 按最新消息时间排序，置顶会话保持在前
      conversations.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        final aTime = a.lastMessageTime ?? a.updatedAt ?? DateTime(1970);
        final bTime = b.lastMessageTime ?? b.updatedAt ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });
      
      state = state.copyWith(conversations: conversations);
      print('✅ 新会话已添加到列表: $conversationId');
    } catch (e) {
      print('❌ 获取新会话失败: $e');
      // 失败时刷新整个列表
      await refresh();
    }
  }
}

/// Provider
final conversationListProvider =
    StateNotifierProvider<ConversationListNotifier, ConversationListState>(
  (ref) => ConversationListNotifier(ref.watch(conversationRepositoryProvider), ref),
);

/// 单个会话 Provider
final conversationProvider =
    FutureProvider.family<Conversation, String>((ref, id) async {
  final repository = ref.watch(conversationRepositoryProvider);
  return repository.getConversation(id);
});