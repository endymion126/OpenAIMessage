// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

User _$UserFromJson(Map<String, dynamic> json) => User(
      id: json['id'] as String,
      phone: json['phone'] as String,
      nickname: json['nickname'] as String,
      avatar: json['avatar'] as String?,
      avatarColor: json['avatar_color'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      gender: json['gender'] as String?,
      birthday: json['birthday'] as String?,
      bio: json['bio'] as String?,
      interests: (json['interests'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$UserToJson(User instance) => <String, dynamic>{
      'id': instance.id,
      'phone': instance.phone,
      'nickname': instance.nickname,
      'avatar': instance.avatar,
      'avatar_color': instance.avatarColor,
      'created_at': instance.createdAt?.toIso8601String(),
      'gender': instance.gender,
      'birthday': instance.birthday,
      'bio': instance.bio,
      'interests': instance.interests,
    };
