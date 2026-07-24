/// WebSocket Provider
/// 
/// 全局 WebSocket 管理器，在应用启动时自动连接
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/auth_state.dart';
import '../network/websocket_manager.dart';
import '../network/websocket_dispatcher.dart';
import '../services/foreground_service.dart';

/// WebSocket 连接状态 Provider
final wsConnectionProvider = StateNotifierProvider<WsConnectionNotifier, bool>((ref) {
  return WsConnectionNotifier(ref);
});

class WsConnectionNotifier extends StateNotifier<bool> {
  final Ref _ref;
  bool _started = false;
  
  WsConnectionNotifier(this._ref) : super(false) {
    // 检查当前认证状态
    _checkCurrentState();
    
    // 监听认证状态变化
    _ref.listen<AuthState>(authStateProvider, (prev, next) {
      if (next is AuthAuthenticated && !_started) {
        _connect(next.accessToken);
      } else if (next is AuthUnauthenticated) {
        _disconnect();
      }
    });
  }
  
  void _checkCurrentState() {
    final currentState = _ref.read(authStateProvider);
    if (currentState is AuthAuthenticated && !_started) {
      _connect(currentState.accessToken);
    }
  }
  
  Future<void> _connect(String token) async {
    if (_started) return;
    
    debugPrint('🔌 WebSocket 开始连接，token: ${token.substring(0, 20)}...');
    
    // 设置当前用户ID（从 auth state 获取）
    final authState = _ref.read(authStateProvider);
    if (authState is AuthAuthenticated) {
      WebSocketManager.instance.currentUserId = authState.user.id;
      debugPrint('🔌 设置当前用户ID: ${authState.user.id}');
    }
    
    // 启动前台服务（保持 WebSocket 稳定）
    await ForegroundServiceManager().startService();
    debugPrint('🔌 前台服务已启动');
    
    WebSocketManager.instance.connect(token: token);
    WebSocketDispatcher.instance.start();
    _started = true;
    state = true;
  }
  
  void _disconnect() {
    WebSocketDispatcher.instance.stop();
    WebSocketManager.instance.disconnect();
    
    // 停止前台服务
    ForegroundServiceManager().stopService();
    debugPrint('🔌 前台服务已停止');
    
    _started = false;
    state = false;
  }
}

/// App 生命周期监听器
class AppLifecycleObserver extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('🔔 App 生命周期变化: $state');
    
    if (state == AppLifecycleState.paused) {
      // App 进入后台
      WebSocketDispatcher.instance.isInBackground = true;
      debugPrint('🔔 App 进入后台，设置 isInBackground = true');
    } else if (state == AppLifecycleState.resumed) {
      // App 回到前台
      WebSocketDispatcher.instance.isInBackground = false;
      debugPrint('🔔 App 回到前台，设置 isInBackground = false');
    }
  }
}