import 'dart:convert';
import 'package:dio/dio.dart';

import '../models/user.dart';

/// 用户API服务
class UserRepository {
  final Dio _apiClient;

  UserRepository(this._apiClient);

  /// 获取当前用户信息
  Future<User?> getCurrentUser() async {
    try {
      final response = await _apiClient.get('/v1/users/me');
      if (response.statusCode == 200) {
        final data = response.data;
        return User(
          id: data['id'],
          phone: data['phone'],
          nickname: data['nickname'],
          avatar: data['avatar'],
          gender: data['gender'],
          birthday: data['birthday'],
          bio: data['bio'],
          interests: data['interests'] != null 
              ? List<String>.from(data['interests']) 
              : null,
        );
      }
      return null;
    } catch (e) {
      print('获取用户信息失败: $e');
      return null;
    }
  }

  /// 更新用户资料
  Future<bool> updateProfile({
    String? nickname,
    String? avatar,
    String? gender,
    String? birthday,
    String? bio,
    List<String>? interests,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (nickname != null) data['nickname'] = nickname;
      if (avatar != null) data['avatar'] = avatar;
      if (gender != null) data['gender'] = gender;
      if (birthday != null) data['birthday'] = birthday;
      if (bio != null) data['bio'] = bio;
      if (interests != null) data['interests'] = jsonEncode(interests);

      print('🔄 更新资料: $data');
      final response = await _apiClient.patch('/v1/users/me', data: data);
      print('✅ 响应: ${response.statusCode} ${response.data}');
      return response.statusCode == 200;
    } catch (e) {
      print('❌ 更新资料失败: $e');
      return false;
    }
  }

  /// 上传头像
  Future<String?> uploadAvatar(String filePath) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath),
        'type': 'image',
      });
      
      final response = await _apiClient.post(
        '/v1/upload',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      
      if (response.statusCode == 200) {
        return response.data['url'];
      }
      return null;
    } catch (e) {
      print('上传头像失败: $e');
      return null;
    }
  }
}