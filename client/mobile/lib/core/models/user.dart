import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

/// 用户模型
@JsonSerializable()
class User {
  final String id;
  final String phone;
  final String nickname;
  final String? avatar;
  
  // 可选字段，后端可能不返回
  @JsonKey(name: 'avatar_color')
  final String? avatarColor;
  
  @JsonKey(name: 'created_at')
  final DateTime? createdAt;
  
  User({
    required this.id,
    required this.phone,
    required this.nickname,
    this.avatar,
    this.avatarColor,
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  
  Map<String, dynamic> toJson() => _$UserToJson(this);
}