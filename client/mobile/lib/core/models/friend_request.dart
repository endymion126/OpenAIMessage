/// 好友请求模型
class FriendRequest {
  final String id;
  final String userId;
  final String nickname;
  final String? avatar;
  final String? message;
  final DateTime createdAt;
  
  FriendRequest({
    required this.id,
    required this.userId,
    required this.nickname,
    this.avatar,
    this.message,
    required this.createdAt,
  });
  
  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      nickname: json['nickname'] as String,
      avatar: json['avatar'] as String?,
      message: json['message'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'nickname': nickname,
      'avatar': avatar,
      'message': message,
      'created_at': createdAt.toIso8601String(),
    };
  }
}