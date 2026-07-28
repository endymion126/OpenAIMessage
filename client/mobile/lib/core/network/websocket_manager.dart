/// WebSocket 管理器
/// 
/// 管理与服务端的实时长连接
/// 支持消息收发、心跳、重连
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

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
  String? _savedToken; // 保存 token 用于重连
  String? _currentUserId; // 当前用户ID
  
  final _statusController = StreamController<ConnectionStatus>.broadcast();
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  
  ConnectionStatus _status = ConnectionStatus.disconnected;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 10; // 增加重连次数
  static const Duration _heartbeatInterval = Duration(seconds: 15); // 心跳间隔缩短为15秒
  static const Duration _reconnectDelay = Duration(seconds: 1); // 初始重连延迟
  static const Duration _maxReconnectDelay = Duration(seconds: 60); // 最大重连延迟
  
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
  
  /// 当前用户ID
  String? get currentUserId => _currentUserId;
  
  /// 设置当前用户ID
  set currentUserId(String? id) => _currentUserId = id;
  
  /// 连接WebSocket
  Future<void> connect({String? token}) async {
    if (_status == ConnectionStatus.connected || 
        _status == ConnectionStatus.connecting) {
      return;
    }
    
    // 保存 token 用于重连
    if (token != null) {
      _savedToken = token;
    }
    
    _updateStatus(ConnectionStatus.connecting);
    
    try {
      final wsUrl = _getWebSocketUrl(_savedToken);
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
      await _channel!.sink.close();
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
      'data': {
        'conversation_id': conversationId,
        'content': content,
        'client_msg_id': clientMsgId ?? DateTime.now().millisecondsSinceEpoch.toString(),
        'sender_type': 'human',
      },
    });
  }

  /// 发送 Agent 回复消息（托管模式下 AI 分身自动回复）
  void sendAgentMessage({
    required String conversationId,
    required String content,
    required String? agentId,
    String? clientMsgId,
  }) {
    send({
      'type': 'message',
      'data': {
        'conversation_id': conversationId,
        'content': content,
        'client_msg_id': clientMsgId ?? DateTime.now().millisecondsSinceEpoch.toString(),
        'sender_type': 'agent',
        'agent_id': agentId,
      },
    });
  }
  
  /// 发送图片消息
  void sendImageMessage({
    required String conversationId,
    required String imageUrl,
    String? thumbnail,
    Map<String, dynamic>? metadata,
    String? clientMsgId,
  }) {
    send({
      'type': 'message',
      'data': {
        'conversation_id': conversationId,
        'body': {
          'type': 'image',
          'url': imageUrl,
          'thumbnail': thumbnail,
          'metadata': metadata,
        },
        'client_msg_id': clientMsgId ?? DateTime.now().millisecondsSinceEpoch.toString(),
        'sender_type': 'human',
      },
    });
  }
  
  /// 发送视频消息
  void sendVideoMessage({
    required String conversationId,
    required String videoUrl,
    String? thumbnail,
    Map<String, dynamic>? metadata,
    String? clientMsgId,
  }) {
    send({
      'type': 'message',
      'data': {
        'conversation_id': conversationId,
        'body': {
          'type': 'video',
          'url': videoUrl,
          'thumbnail': thumbnail,
          'metadata': metadata,
        },
        'client_msg_id': clientMsgId ?? DateTime.now().millisecondsSinceEpoch.toString(),
        'sender_type': 'human',
      },
    });
  }
  
  /// 发送音频消息
  void sendAudioMessage({
    required String conversationId,
    required String audioUrl,
    int? duration,
    Map<String, dynamic>? metadata,
    String? clientMsgId,
  }) {
    send({
      'type': 'message',
      'data': {
        'conversation_id': conversationId,
        'body': {
          'type': 'audio',
          'url': audioUrl,
          'metadata': {
            ...?metadata,
            'duration': duration,
          },
        },
        'client_msg_id': clientMsgId ?? DateTime.now().millisecondsSinceEpoch.toString(),
        'sender_type': 'human',
      },
    });
  }
  
  /// 发送已读回执
  void sendReadReceipt({
    required String conversationId,
    required int lastReadSeq,
  }) {
    send({
      'type': 'read',
      'data': {
        'conversation_id': conversationId,
        'last_read_seq': lastReadSeq,
      },
    });
  }
  
  String _getWebSocketUrl(String? token) {
    // 优先使用环境变量，其次使用编译时常量，最后使用默认值
    String wsUrl = dotenv.env['WS_URL'] ?? 
        const String.fromEnvironment(
          'WS_URL',
          defaultValue: 'ws://192.168.1.13:8080/ws',
        );
    
    print('WebSocket URL: $wsUrl'); // 调试用
    
    if (token != null) {
      final urlWithToken = '$wsUrl?token=$token';
      debugPrint('🔌 WebSocket URL with token: ${urlWithToken.replaceAll(token, 'TOKEN')}');
      return urlWithToken;
    }
    debugPrint('⚠️ WebSocket URL without token');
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
      debugPrint('Max reconnect attempts reached, will retry later');
      // 重置重连次数，允许后续重连
      Future.delayed(const Duration(minutes: 5), () {
        _reconnectAttempts = 0;
        _scheduleReconnect();
      });
      return;
    }
    
    _updateStatus(ConnectionStatus.reconnecting);
    _reconnectAttempts++;
    
    // 指数退避：1s, 2s, 4s, 8s, 16s, 32s, 60s...
    final delaySeconds = min(
      _reconnectDelay.inSeconds * (1 << (_reconnectAttempts - 1)),
      _maxReconnectDelay.inSeconds,
    );
    final delay = Duration(seconds: delaySeconds);
    
    debugPrint('Scheduling reconnect in ${delay.inSeconds}s (attempt $_reconnectAttempts/$_maxReconnectAttempts)');
    
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      connect(); // 使用保存的 token 重连
    });
  }
  
  void dispose() {
    disconnect();
    _statusController.close();
    _messageController.close();
  }
}