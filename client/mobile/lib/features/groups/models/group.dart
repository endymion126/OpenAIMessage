import 'package:json_annotation/json_annotation.dart';

part 'group.g.dart';

/// 群成员角色
enum GroupMemberRole {
  owner,
  admin,
  member,
}

/// 群组
@JsonSerializable()
class Group {
  final String id;
  
  final String name;
  
  final String? avatar;
  
  @JsonKey(name: 'conversation_id')
  final String conversationId;
  
  @JsonKey(name: 'owner_id')
  final String ownerId;
  
  @JsonKey(name: 'member_count')
  final int memberCount;
  
  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  Group({
    required this.id,
    required this.name,
    this.avatar,
    required this.conversationId,
    required this.ownerId,
    required this.memberCount,
    required this.createdAt,
  });

  factory Group.fromJson(Map<String, dynamic> json) => _$GroupFromJson(json);

  Map<String, dynamic> toJson() => _$GroupToJson(this);
}

/// 群成员
@JsonSerializable()
class GroupMember {
  @JsonKey(name: 'user_id')
  final String userId;
  
  final String nickname;
  
  final String? avatar;
  
  final String role;
  
  @JsonKey(name: 'joined_at')
  final DateTime joinedAt;

  GroupMember({
    required this.userId,
    required this.nickname,
    this.avatar,
    required this.role,
    required this.joinedAt,
  });

  factory GroupMember.fromJson(Map<String, dynamic> json) =>
      _$GroupMemberFromJson(json);

  Map<String, dynamic> toJson() => _$GroupMemberToJson(this);

  bool get isOwner => role == 'owner';
  bool get isAdmin => role == 'admin';
}