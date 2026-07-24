import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 前台服务管理器
/// 
/// 用于保持 WebSocket 在后台稳定运行
class ForegroundServiceManager {
  static const _channel = MethodChannel('com.example.aimessage/service');
  
  static final ForegroundServiceManager _instance = ForegroundServiceManager._internal();
  factory ForegroundServiceManager() => _instance;
  ForegroundServiceManager._internal();
  
  bool _isRunning = false;
  
  /// 服务是否正在运行
  bool get isRunning => _isRunning;
  
  /// 启动前台服务
  Future<bool> startService() async {
    if (_isRunning) {
      debugPrint('🔧 前台服务已在运行');
      return true;
    }
    
    try {
      final result = await _channel.invokeMethod<bool>('startForegroundService');
      _isRunning = result ?? false;
      debugPrint('🔧 前台服务启动: $_isRunning');
      return _isRunning;
    } catch (e) {
      debugPrint('❌ 启动前台服务失败: $e');
      return false;
    }
  }
  
  /// 停止前台服务
  Future<bool> stopService() async {
    if (!_isRunning) {
      debugPrint('🔧 前台服务未运行');
      return true;
    }
    
    try {
      final result = await _channel.invokeMethod<bool>('stopForegroundService');
      _isRunning = false;
      debugPrint('🔧 前台服务已停止');
      return result ?? true;
    } catch (e) {
      debugPrint('❌ 停止前台服务失败: $e');
      return false;
    }
  }
  
  /// 检查服务状态
  Future<bool> checkServiceStatus() async {
    try {
      final result = await _channel.invokeMethod<bool>('isServiceRunning');
      _isRunning = result ?? false;
      return _isRunning;
    } catch (e) {
      debugPrint('❌ 检查服务状态失败: $e');
      return false;
    }
  }
}