import 'package:json_annotation/json_annotation.dart';

part 'conversation.g.dart';

/// 会话模型
@JsonSerializable()
class Conversation {
  final String id;
  final String type; // direct, group
  final String mode; // human, hosted, paused
  final String? name;
  final String? avatar;
  final String? avatarColor;
  
  @JsonKey(name: 'last_message')
  final String? lastMessage;
  
  @JsonKey(name: 'last_message_time')
  final DateTime? lastMessageTime;
  
  @JsonKey(name: 'unread')
  final int unreadCount;
  
  @JsonKey(name: 'updated_at')
  final DateTime? updatedAt;  // 改为可空
  
  @JsonKey(name: 'member_count')
  final int memberCount;  // 群聊成员数量
  
  @JsonKey(name: 'owner_id')
  final String? ownerId;  // 群主ID
  
  @JsonKey(name: 'is_pinned')
  final bool isPinned;
  
  @JsonKey(name: 'is_muted')
  final bool isMuted;
  
  @JsonKey(name: 'host_agent_id')
  final String? hostingAgentId;
  
  @JsonKey(name: 'host_agent_name')
  final String? hostingAgentName;
  
  @JsonKey(name: 'summary')
  final String? summary;

  Conversation({
    required this.id,
    required this.type,
    required this.mode,
    this.name,
    this.avatar,
    this.avatarColor,
    this.lastMessage,
    this.lastMessageTime,
    this.unreadCount = 0,
    this.updatedAt,
    this.memberCount = 0,
    this.ownerId,
    this.isPinned = false,
    this.isMuted = false,
    this.hostingAgentId,
    this.hostingAgentName,
    this.summary,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    print('🔍 解析会话数据: $json');
    
    try {
      final conv = _$ConversationFromJson(json);
      print('✅ 会话解析成功: id=${conv.id}, mode=${conv.mode}');
      return conv;
    } catch (e, stackTrace) {
      print('❌ 会话解析失败: $e');
      print('❌ 失败的数据: $json');
      print('❌ 堆栈: $stackTrace');
      rethrow;
    }
  }
  
  Map<String, dynamic> toJson() => _$ConversationToJson(this);

  /// 是否托管中
  bool get isHosted => mode == 'hosted' && hostingAgentId != null;
  
  /// 是否需要接管
  bool get needsTakeover => mode == 'paused';

  /// 显示名称（优先自定义名称，其次对方名称）
  String get displayName => name ?? '未知会话';

  Conversation copyWith({
    String? id,
    String? type,
    String? mode,
    String? name,
    String? avatar,
    String? avatarColor,
    String? lastMessage,
    DateTime? lastMessageTime,
    int? unreadCount,
    DateTime? updatedAt,
    int? memberCount,
    String? ownerId,
    bool? isPinned,
    bool? isMuted,
    String? hostingAgentId,
    String? hostingAgentName,
    String? summary,
  }) {
    return Conversation(
      id: id ?? this.id,
      type: type ?? this.type,
      mode: mode ?? this.mode,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      avatarColor: avatarColor ?? this.avatarColor,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      updatedAt: updatedAt ?? this.updatedAt,
      memberCount: memberCount ?? this.memberCount,
      ownerId: ownerId ?? this.ownerId,
      isPinned: isPinned ?? this.isPinned,
      isMuted: isMuted ?? this.isMuted,
      hostingAgentId: hostingAgentId ?? this.hostingAgentId,
      hostingAgentName: hostingAgentName ?? this.hostingAgentName,
      summary: summary ?? this.summary,
    );
  }
}