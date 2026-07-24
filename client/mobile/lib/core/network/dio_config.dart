import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Dio 网络配置类
/// 解决鸿蒙/安卓访问本地HTTP服务证书校验问题
class DioConfig {
  /// 创建配置好的Dio实例
  /// - 关闭SSL证书校验（本地HTTP服务不需要）
  /// - 设置超时时间
  /// - 配置局域网调试友好参数
  static Dio createDio({
    Duration connectTimeout = const Duration(seconds: 10),
    Duration receiveTimeout = const Duration(seconds: 10),
    Duration sendTimeout = const Duration(seconds: 10),
  }) {
    final dio = Dio(BaseOptions(
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      sendTimeout: sendTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // 忽略证书校验，解决本地http/自签名证书报错
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        
        // 允许所有证书（仅用于开发调试）
        client.badCertificateCallback = (cert, host, port) => true;
        
        return client;
      },
    );

    // 添加日志拦截器（调试模式）
    dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      error: true,
    ));

    return dio;
  }

  /// 为WebSocket连接创建优化的Dio实例
  static Dio createWebSocketReadyDio() {
    return createDio(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 30), // WebSocket长连接
      sendTimeout: const Duration(seconds: 5),
    );
  }
}