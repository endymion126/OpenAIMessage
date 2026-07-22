/// API 客户端
/// 
/// 基于 Dio 的 HTTP 客户端
/// 支持认证、拦截器、错误处理

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  static ApiClient? _instance;
  static Dio? _dio;
  
  ApiClient._();
  
  static ApiClient get instance {
    _instance ??= ApiClient._();
    return _instance!;
  }
  
  Dio get dio {
    _dio ??= _createDio();
    return _dio!;
  }
  
  Dio _createDio() {
    final dio = Dio(BaseOptions(
      baseUrl: _getBaseUrl(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));
    
    // 添加拦截器
    dio.interceptors.addAll([
      // 认证拦截器
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // 从安全存储获取token
          // final token = await SecureStorage.getToken();
          // if (token != null) {
          //   options.headers['Authorization'] = 'Bearer $token';
          // }
          return handler.next(options);
        },
        onError: (error, handler) async {
          // 401自动刷新token
          if (error.response?.statusCode == 401) {
            // TODO: 刷新token逻辑
          }
          return handler.next(error);
        },
      ),
      
      // 日志拦截器 (仅开发环境)
      if (kDebugMode)
        LogInterceptor(
          request: true,
          requestHeader: true,
          requestBody: true,
          responseHeader: false,
          responseBody: true,
          error: true,
        ),
    ]);
    
    return dio;
  }
  
  String _getBaseUrl() {
    // 根据编译环境选择API地址
    const baseUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://localhost:8080',
    );
    return baseUrl;
  }
}

/// API 响应包装
class ApiResponse<T> {
  final T? data;
  final int? code;
  final String? message;
  final bool success;
  
  ApiResponse({
    this.data,
    this.code,
    this.message,
    required this.success,
  });
  
  factory ApiResponse.success(T data) => ApiResponse(
    data: data,
    success: true,
  );
  
  factory ApiResponse.error(String message, {int? code}) => ApiResponse(
    message: message,
    code: code,
    success: false,
  );
}

/// API 端点
class ApiEndpoints {
  ApiEndpoints._();
  
  // 认证
  static const String authSendCode = '/v1/auth/send-code';
  static const String authLogin = '/v1/auth/login';
  static const String authRegister = '/v1/auth/register';
  static const String authRefresh = '/v1/auth/refresh';
  
  // 用户
  static const String userMe = '/v1/users/me';
  static const String userUpdate = '/v1/users/me';
  
  // 会话
  static const String conversations = '/v1/conversations';
  static String conversation(String id) => '/v1/conversations/$id';
  
  // 消息
  static String messages(String convId) => '/v1/conversations/$convId/messages';
  
  // 分身
  static const String agents = '/v1/agents';
  static String agent(String id) => '/v1/agents/$id';
  static String agentHosting(String id) => '/v1/agents/$id/hosting-rules';
  
  // 供应商
  static const String providers = '/v1/providers';
  static String providerKey(String id) => '/v1/providers/$id/keys';
  
  // 轻友圈
  static const String moments = '/v1/moments';
  static String momentDrafts = '/v1/moments/drafts';
  
  // 用量
  static const String usage = '/v1/usage/summary';
}