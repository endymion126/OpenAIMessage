// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Group _$GroupFromJson(Map<String, dynamic> json) => Group(
      id: json['id'] as String,
      name: json['name'] as String,
      avatar: json['avatar'] as String?,
      conversationId: json['conversation_id'] as String,
      ownerId: json['owner_id'] as String,
      memberCount: (json['member_count'] as num).toInt(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$GroupToJson(Group instance) => <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'avatar': instance.avatar,
      'conversation_id': instance.conversationId,
      'owner_id': instance.ownerId,
      'member_count': instance.memberCount,
      'created_at': instance.createdAt.toIso8601String(),
    };

GroupMember _$GroupMemberFromJson(Map<String, dynamic> json) => GroupMember(
      userId: json['user_id'] as String,
      nickname: json['nickname'] as String,
      avatar: json['avatar'] as String?,
      role: json['role'] as String,
      joinedAt: DateTime.parse(json['joined_at'] as String),
    );

Map<String, dynamic> _$GroupMemberToJson(GroupMember instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'nickname': instance.nickname,
      'avatar': instance.avatar,
      'role': instance.role,
      'joined_at': instance.joinedAt.toIso8601String(),
    };
