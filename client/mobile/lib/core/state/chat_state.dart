import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 会话模型
class Conversation {
  final String id;
  final String name;
  final String? avatar;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final bool hosted;
  final String? agentName;
  
  const Conversation({
    required this.id,
    required this.name,
    this.avatar,
    required this.lastMessage,
    required this.lastMessageTime,
    this.unreadCount = 0,
    this.hosted = false,
    this.agentName,
  });
  
  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
    id: json['id'] as String,
    name: json['name'] as String,
    avatar: json['avatar'] as String?,
    lastMessage: json['last_message'] as String,
    lastMessageTime: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] ?? 0),
    unreadCount: json['unread'] as int? ?? 0,
    hosted: json['hosted'] as bool? ?? false,
    agentName: json['agent_name'] as String?,
  );
}

/// 会话列表状态
class ConversationsNotifier extends StateNotifier<AsyncValue<List<Conversation>>> {
  final Ref ref;
  
  ConversationsNotifier(this.ref) : super(const AsyncValue.loading()) {
    loadConversations();
  }
  
  Future<void> loadConversations() async {
    state = const AsyncValue.loading();
    
    try {
      // TODO: 调用实际 API
      await Future.delayed(const Duration(milliseconds: 500));
      
      // 模拟数据
      final conversations = [
        Conversation(
          id: 'c_1',
          name: '沈知遥',
          lastMessage: '好的，明天见！',
          lastMessageTime: DateTime.now().subtract(const Duration(minutes: 30)),
          unreadCount: 0,
          hosted: true,
          agentName: '商务分身',
        ),
        Conversation(
          id: 'c_2',
          name: '林小满',
          lastMessage: '周末露营去哪里？',
          lastMessageTime: DateTime.now().subtract(const Duration(hours: 2)),
          unreadCount: 3,
          hosted: false,
        ),
        Conversation(
          id: 'c_3',
          name: '周末露营小分队',
          lastMessage: '[图片]',
          lastMessageTime: DateTime.now().subtract(const Duration(days: 1)),
          unreadCount: 12,
          hosted: true,
          agentName: '兴趣分身',
        ),
      ];
      
      state = AsyncValue.data(conversations);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
  
  Future<void> refresh() async {
    await loadConversations();
  }
}

/// 消息模型
class Message {
  final String id;
  final int seq;
  final String senderType; // 'me', 'them', 'agent'
  final String content;
  final DateTime createdAt;
  final bool fromAgent;
  final String? agentName;
  
  const Message({
    required this.id,
    required this.seq,
    required this.senderType,
    required this.content,
    required this.createdAt,
    this.fromAgent = false,
    this.agentName,
  });
}

/// 消息列表状态
class MessagesNotifier extends StateNotifier<AsyncValue<List<Message>>> {
  final Ref ref;
  final String conversationId;
  
  MessagesNotifier(this.ref, this.conversationId) : super(const AsyncValue.loading()) {
    loadMessages();
  }
  
  Future<void> loadMessages() async {
    state = const AsyncValue.loading();
    
    try {
      // TODO: 调用实际 API
      await Future.delayed(const Duration(milliseconds: 300));
      
      final messages = [
        Message(
          id: 'm_1',
          seq: 1,
          senderType: 'them',
          content: '你好，最近项目进展怎么样？',
          createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        ),
        Message(
          id: 'm_2',
          seq: 2,
          senderType: 'agent',
          content: '项目进展顺利，目前完成了80%，预计下周可以交付第一版。',
          createdAt: DateTime.now().subtract(const Duration(minutes: 55)),
          fromAgent: true,
          agentName: '商务分身',
        ),
        Message(
          id: 'm_3',
          seq: 3,
          senderType: 'them',
          content: '太好了！有什么需要支持的吗？',
          createdAt: DateTime.now().subtract(const Duration(minutes: 50)),
        ),
        Message(
          id: 'm_4',
          seq: 4,
          senderType: 'agent',
          content: '目前一切顺利，如果有测试资源的话可以安排一下。谢谢关心！',
          createdAt: DateTime.now().subtract(const Duration(minutes: 45)),
          fromAgent: true,
          agentName: '商务分身',
        ),
        Message(
          id: 'm_5',
          seq: 5,
          senderType: 'them',
          content: '好的，明天见！',
          createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
        ),
      ];
      
      state = AsyncValue.data(messages);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
  
  Future<void> sendMessage(String content) async {
    if (state.hasValue) {
      final newMessage = Message(
        id: 'm_${DateTime.now().millisecondsSinceEpoch}',
        seq: state.value!.length + 1,
        senderType: 'me',
        content: content,
        createdAt: DateTime.now(),
      );
      
      state = AsyncValue.data([...state.value!, newMessage]);
      
      // TODO: 实际发送到服务器
    }
  }
}

/// Providers
final conversationsProvider = StateNotifierProvider<ConversationsNotifier, AsyncValue<List<Conversation>>>((ref) {
  return ConversationsNotifier(ref);
});

final messagesProvider = StateNotifierProvider.family<MessagesNotifier, AsyncValue<List<Message>>, String>((ref, conversationId) {
  return MessagesNotifier(ref, conversationId);
});

/// 当前选中的会话
final selectedConversationProvider = StateProvider<String?>((ref) => null);