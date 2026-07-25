// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conversation.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Conversation _$ConversationFromJson(Map<String, dynamic> json) => Conversation(
      id: json['id'] as String,
      type: json['type'] as String,
      mode: json['mode'] as String,
      name: json['name'] as String?,
      avatar: json['avatar'] as String?,
      avatarColor: json['avatarColor'] as String?,
      lastMessage: json['last_message'] as String?,
      lastMessageTime: json['last_message_time'] == null
          ? null
          : DateTime.parse(json['last_message_time'] as String),
      unreadCount: (json['unread'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
      memberCount: (json['member_count'] as num?)?.toInt() ?? 0,
      ownerId: json['owner_id'] as String?,
      isPinned: json['is_pinned'] as bool? ?? false,
      isMuted: json['is_muted'] as bool? ?? false,
      hostingAgentId: json['host_agent_id'] as String?,
      hostingAgentName: json['host_agent_name'] as String?,
    );

Map<String, dynamic> _$ConversationToJson(Conversation instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': instance.type,
      'mode': instance.mode,
      'name': instance.name,
      'avatar': instance.avatar,
      'avatarColor': instance.avatarColor,
      'last_message': instance.lastMessage,
      'last_message_time': instance.lastMessageTime?.toIso8601String(),
      'unread': instance.unreadCount,
      'updated_at': instance.updatedAt?.toIso8601String(),
      'member_count': instance.memberCount,
      'owner_id': instance.ownerId,
      'is_pinned': instance.isPinned,
      'is_muted': instance.isMuted,
      'host_agent_id': instance.hostingAgentId,
      'host_agent_name': instance.hostingAgentName,
    };
