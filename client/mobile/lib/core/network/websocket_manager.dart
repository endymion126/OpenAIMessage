/// WebSocket 管理器
/// 
/// 管理与服务端的实时长连接
/// 支持消息收发、心跳、重连

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;

enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

class WebSocketManager {
  static WebSocketManager? _instance;
  
  WebSocketChannel? _channel;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  
  final _statusController = StreamController<ConnectionStatus>.broadcast();
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  
  ConnectionStatus _status = ConnectionStatus.disconnected;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const Duration _heartbeatInterval = Duration(seconds: 30);
  static const Duration _reconnectDelay = Duration(seconds: 3);
  
  WebSocketManager._();
  
  static WebSocketManager get instance {
    _instance ??= WebSocketManager._();
    return _instance!;
  }
  
  /// 连接状态流
  Stream<ConnectionStatus> get statusStream => _statusController.stream;
  
  /// 消息流
  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;
  
  /// 当前状态
  ConnectionStatus get status => _status;
  
  /// 连接WebSocket
  Future<void> connect({String? token}) async {
    if (_status == ConnectionStatus.connected || 
        _status == ConnectionStatus.connecting) {
      return;
    }
    
    _updateStatus(ConnectionStatus.connecting);
    
    try {
      final wsUrl = _getWebSocketUrl(token);
      debugPrint('WebSocket connecting to: $wsUrl');
      
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      
      // 监听消息
      _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );
      
      _updateStatus(ConnectionStatus.connected);
      _reconnectAttempts = 0;
      _startHeartbeat();
      
      debugPrint('WebSocket connected successfully');
    } catch (e) {
      debugPrint('WebSocket connection failed: $e');
      _updateStatus(ConnectionStatus.disconnected);
      _scheduleReconnect();
    }
  }
  
  /// 断开连接
  Future<void> disconnect() async {
    _stopHeartbeat();
    _reconnectTimer?.cancel();
    
    if (_channel != null) {
      await _channel!.close(status.goingAway);
      _channel = null;
    }
    
    _updateStatus(ConnectionStatus.disconnected);
  }
  
  /// 发送消息
  void send(Map<String, dynamic> data) {
    if (_status != ConnectionStatus.connected || _channel == null) {
      debugPrint('WebSocket not connected, cannot send');
      return;
    }
    
    _channel!.sink.add(jsonEncode(data));
  }
  
  /// 发送文本消息
  void sendTextMessage({
    required String conversationId,
    required String content,
    String? clientMsgId,
  }) {
    send({
      'type': 'message',
      'action': 'send',
      'conversation_id': conversationId,
      'body': {
        'type': 'text',
        'content': content,
      },
      'client_msg_id': clientMsgId ?? DateTime.now().millisecondsSinceEpoch.toString(),
    });
  }
  
  /// 发送已读回执
  void sendReadReceipt({
    required String conversationId,
    required int lastReadSeq,
  }) {
    send({
      'type': 'read',
      'conversation_id': conversationId,
      'last_read_seq': lastReadSeq,
    });
  }
  
  String _getWebSocketUrl(String? token) {
    const wsUrl = String.fromEnvironment(
      'WS_URL',
      defaultValue: 'ws://localhost:8080/ws',
    );
    if (token != null) {
      return '$wsUrl?token=$token';
    }
    return wsUrl;
  }
  
  void _updateStatus(ConnectionStatus newStatus) {
    if (_status != newStatus) {
      _status = newStatus;
      _statusController.add(newStatus);
    }
  }
  
  void _onMessage(dynamic message) {
    try {
      final data = jsonDecode(message) as Map<String, dynamic>;
      debugPrint('WebSocket received: $data');
      _messageController.add(data);
    } catch (e) {
      debugPrint('Failed to parse WebSocket message: $e');
    }
  }
  
  void _onError(dynamic error) {
    debugPrint('WebSocket error: $error');
    _updateStatus(ConnectionStatus.disconnected);
    _scheduleReconnect();
  }
  
  void _onDone() {
    debugPrint('WebSocket closed');
    _updateStatus(ConnectionStatus.disconnected);
    _scheduleReconnect();
  }
  
  void _startHeartbeat() {
    _stopHeartbeat();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      send({'type': 'ping'});
    });
  }
  
  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }
  
  void _scheduleReconnect() {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      debugPrint('Max reconnect attempts reached');
      return;
    }
    
    _updateStatus(ConnectionStatus.reconnecting);
    _reconnectAttempts++;
    
    final delay = Duration(
      seconds: _reconnectDelay.inSeconds * _reconnectAttempts,
    );
    
    debugPrint('Scheduling reconnect in ${delay.inSeconds}s (attempt $_reconnectAttempts)');
    
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      connect();
    });
  }
  
  void dispose() {
    disconnect();
    _statusController.close();
    _messageController.close();
  }
}