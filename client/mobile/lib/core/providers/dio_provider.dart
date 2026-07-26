import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../state/auth_state.dart';

/// Dio 客户端 Provider
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: dotenv.env['API_BASE_URL'] ?? 'http://localhost:8080',
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    // 不要设置全局 Content-Type，让 Dio 根据请求类型自动设置
  ));
  
  // 添加认证拦截器（自动添加 Authorization header）
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      // 从 authState 获取 token
      final authState = ref.read(authStateProvider);
      if (authState is AuthAuthenticated) {
        options.headers['Authorization'] = 'Bearer ${authState.accessToken}';
      }
      handler.next(options);
    },
  ));
  
  // 添加日志拦截器
  dio.interceptors.add(LogInterceptor(
    request: true,
    responseBody: true,
    error: true,
  ));
  
  // 添加 401 拦截器
  dio.interceptors.add(InterceptorsWrapper(
    onError: (error, handler) {
      if (error.response?.statusCode == 401) {
        // Token 过期，清除认证状态
        print('⚠️ 收到 401 响应，清除认证状态');
        ref.read(authStateProvider.notifier).logout();
      }
      handler.next(error);
    },
  ));
  
  return dio;
});