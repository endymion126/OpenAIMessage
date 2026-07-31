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
  
  // 新增字段
  final String? gender;      // 性别: male/female/other
  final String? birthday;    // 生日: YYYY-MM-DD
  final String? bio;         // 个人简介
  final List<String>? interests;  // 爱好标签
  
  User({
    required this.id,
    required this.phone,
    required this.nickname,
    this.avatar,
    this.avatarColor,
    this.createdAt,
    this.gender,
    this.birthday,
    this.bio,
    this.interests,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  
  Map<String, dynamic> toJson() => _$UserToJson(this);
  
  /// 复制并更新部分字段
  User copyWith({
    String? nickname,
    String? avatar,
    String? avatarColor,
    String? gender,
    String? birthday,
    String? bio,
    List<String>? interests,
  }) {
    return User(
      id: id,
      phone: phone,
      nickname: nickname ?? this.nickname,
      avatar: avatar ?? this.avatar,
      avatarColor: avatarColor ?? this.avatarColor,
      createdAt: createdAt,
      gender: gender ?? this.gender,
      birthday: birthday ?? this.birthday,
      bio: bio ?? this.bio,
      interests: interests ?? this.interests,
    );
  }
}