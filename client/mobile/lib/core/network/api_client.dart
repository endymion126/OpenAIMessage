import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../services/token_service.dart';

/// API 客户端 Provider
final apiClientProvider = Provider<Dio>((ref) {
  // 优先使用环境变量，其次使用编译时常量，最后使用默认值
  final baseUrl = dotenv.env['API_BASE_URL'] ?? 
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://192.168.1.13:8080',
      );
  
  print('API Base URL: $baseUrl'); // 调试用
  
  final dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
    headers: {
      'Content-Type': 'application/json',
    },
  ));

  // 获取 token service
  final tokenService = ref.read(tokenServiceProvider);

  // 添加拦截器
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      print('Request: ${options.method} ${options.uri}'); // 调试日志
      
      // 从 TokenService 获取 token
      final token = await tokenService.getAccessToken();
      
      // 如果有 token，添加 Authorization header
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
        print('Added Authorization header: Bearer ${token.substring(0, 20)}...'); // 调试日志
      } else {
        print('No auth token available'); // 调试日志
      }
      
      return handler.next(options);
    },
    onError: (error, handler) {
      print('Error: ${error.message}'); // 调试日志
      print('Error response: ${error.response?.statusCode} - ${error.response?.data}'); // 详细错误日志
      // 统一错误处理
      if (error.response?.statusCode == 401) {
        // Token 过期，刷新或跳转登录
        print('Token expired or invalid, need to refresh or re-login');
      }
      return handler.next(error);
    },
    onResponse: (response, handler) {
      print('Response: ${response.statusCode} ${response.requestOptions.uri}'); // 调试日志
      return handler.next(response);
    },
  ));

  return dio;
});