/// WebSocket Provider
/// 
/// 全局 WebSocket 管理器，在应用启动时自动连接
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/auth_state.dart';
import '../network/websocket_manager.dart';
import '../network/websocket_dispatcher.dart';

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
    
    print('🔌 WebSocket 开始连接，token: ${token.substring(0, 20)}...');
    WebSocketManager.instance.connect(token: token);
    WebSocketDispatcher.instance.start();
    _started = true;
    state = true;
  }
  
  void _disconnect() {
    WebSocketDispatcher.instance.stop();
    WebSocketManager.instance.disconnect();
    _started = false;
    state = false;
  }
}