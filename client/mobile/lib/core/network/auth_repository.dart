import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import 'api_client.dart';

/// 认证结果
class AuthResult {
  final bool success;
  final String? message;
  final User? user;
  final String? accessToken;
  final String? refreshToken;
  final String? devCode; // 开发模式验证码

  AuthResult({
    required this.success,
    this.message,
    this.user,
    this.accessToken,
    this.refreshToken,
    this.devCode,
  });
}

/// 认证 Repository
class AuthRepository {
  final Dio _apiClient;

  AuthRepository(this._apiClient);

  /// 发送验证码
  Future<AuthResult> sendCode({
    required String phone,
    String purpose = 'login',
  }) async {
    try {
      final response = await _apiClient.post('/v1/auth/send-code', data: {
        'phone': phone,
        'purpose': purpose,
      });

      final data = response.data;
      return AuthResult(
        success: true,
        message: '验证码已发送',
        devCode: data['dev_code'], // 开发模式验证码
      );
    } catch (e) {
      return AuthResult(success: false, message: '发送失败: $e');
    }
  }

  /// 登录
  Future<AuthResult> login({
    required String phone,
    required String code,
  }) async {
    try {
      final response = await _apiClient.post('/v1/auth/login', data: {
        'phone': phone,
        'code': code,
      });

      final data = response.data;
      return AuthResult(
        success: true,
        user: User.fromJson(data['user']),
        accessToken: data['access_token'],
        refreshToken: data['refresh_token'],
      );
    } catch (e) {
      return AuthResult(success: false, message: '登录失败: $e');
    }
  }

  /// 刷新 Token
  Future<AuthResult> refreshToken(String refreshToken) async {
    try {
      final response = await _apiClient.post('/v1/auth/refresh', data: {
        'refresh_token': refreshToken,
      });

      final data = response.data;
      return AuthResult(
        success: true,
        accessToken: data['access_token'],
        refreshToken: data['refresh_token'],
      );
    } catch (e) {
      return AuthResult(success: false, message: '刷新失败: $e');
    }
  }
}

/// Provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});