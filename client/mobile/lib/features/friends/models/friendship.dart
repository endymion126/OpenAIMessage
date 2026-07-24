import 'package:json_annotation/json_annotation.dart';

part 'friendship.g.dart';

/// 好友关系状态
enum FriendshipStatus {
  pending,
  accepted,
  blocked,
}

/// 好友申请
@JsonSerializable()
class FriendRequest {
  final String id;
  
  @JsonKey(name: 'user_id')
  final String userId;
  
  final String nickname;
  
  final String? avatar;
  
  final String? message;
  
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  
  @JsonKey(defaultValue: FriendshipStatus.pending)
  final FriendshipStatus status;

  FriendRequest({
    required this.id,
    required this.userId,
    required this.nickname,
    this.avatar,
    this.message,
    required this.createdAt,
    this.status = FriendshipStatus.pending,
  });

  factory FriendRequest.fromJson(Map<String, dynamic> json) =>
      _$FriendRequestFromJson(json);

  Map<String, dynamic> toJson() => _$FriendRequestToJson(this);
}

/// 好友关系
@JsonSerializable()
class Friendship {
  final String id;
  
  @JsonKey(name: 'friend_id')
  final String friendId;
  
  final String nickname;
  
  final String? avatar;
  
  final String? alias;
  
  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  Friendship({
    required this.id,
    required this.friendId,
    required this.nickname,
    this.avatar,
    this.alias,
    required this.createdAt,
  });

  factory Friendship.fromJson(Map<String, dynamic> json) =>
      _$FriendshipFromJson(json);

  Map<String, dynamic> toJson() => _$FriendshipToJson(this);

  String get displayName => alias ?? nickname;
}