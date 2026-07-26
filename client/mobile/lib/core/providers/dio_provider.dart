import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Dio 客户端 Provider
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: dotenv.env['API_BASE_URL'] ?? 'http://localhost:8080',
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    // 不要设置全局 Content-Type，让 Dio 根据请求类型自动设置
  ));
  
  // 添加拦截器（日志）
  dio.interceptors.add(LogInterceptor(
    request: true,
    responseBody: true,
    error: true,
  ));
  
  return dio;
});