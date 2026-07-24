/// WebSocket 消息分发器
/// 
/// 全局单例，负责接收 WebSocket 消息并分发到各个订阅者
/// 解决多页面订阅冲突问题
import 'dart:async';
import 'package:flutter/foundation.dart';

import 'websocket_manager.dart';
import '../services/notification_service.dart';

/// 消息类型
enum WsMessageType {
  message,
  messageAck,
  readAck,
  pong,
  friendRequest, // 好友请求
  friendAutoAccepted, // 好友自动接受（双向请求）
  unknown,
}

/// WebSocket 消息事件
class WsMessageEvent {
  final WsMessageType type;
  final Map<String, dynamic> data;
  
  WsMessageEvent({required this.type, required this.data});
  
  /// 会话ID（如果有）
  String? get conversationId => data['conversation_id'] as String?;
}

/// WebSocket 消息分发器
class WebSocketDispatcher {
  static WebSocketDispatcher? _instance;
  
  final _controller = StreamController<WsMessageEvent>.broadcast();
  StreamSubscription? _wsSubscription;
  bool _isInBackground = false;
  
  WebSocketDispatcher._();
  
  static WebSocketDispatcher get instance {
    _instance ??= WebSocketDispatcher._();
    return _instance!;
  }
  
  /// 消息流（广播模式，支持多个监听者）
  Stream<WsMessageEvent> get stream => _controller.stream;
  
  /// 设置后台状态
  set isInBackground(bool value) => _isInBackground = value;
  
  /// 启动分发器
  void start() {
    if (_wsSubscription != null) {
      debugPrint('⚠️ WebSocketDispatcher 已启动，跳过重复启动');
      return;
    }
    
    debugPrint('🚀 WebSocketDispatcher 启动，开始监听消息流');
    _wsSubscription = WebSocketManager.instance.messageStream.listen((data) {
      final type = _parseType(data['type'] as String?);
      final event = WsMessageEvent(type: type, data: data);
      
      debugPrint('🔔 WebSocket 分发消息: type=$type, data=$data');
      _controller.add(event);
      
      // 消息通知（前台和后台都显示）
      if (type == WsMessageType.message) {
        _showNotification(event);
      }
      
      // 好友请求始终显示通知（前台和后台）
      if (type == WsMessageType.friendRequest) {
        _showFriendRequestNotification(event);
      }
      
      // 好友自动接受（双向请求）
      if (type == WsMessageType.friendAutoAccepted) {
        _showFriendAutoAcceptedNotification(event);
      }
    });
    debugPrint('✅ WebSocketDispatcher 启动完成');
  }
  
  /// 停止分发器
  void stop() {
    _wsSubscription?.cancel();
    _wsSubscription = null;
  }
  
  /// 显示通知
  void _showNotification(WsMessageEvent event) {
    final conversationId = event.conversationId;
    final senderName = event.data['sender_name'] as String? ?? '用户';
    final senderUid = event.data['sender_uid'] as String?;
    // 从 body.content 获取消息内容
    final body = event.data['body'] as Map<String, dynamic>?;
    final content = body?['content'] as String? ?? '新消息';
    
    debugPrint('🔔 准备显示消息通知: senderName=$senderName, senderUid=$senderUid, content=$content');
    debugPrint('🔔 消息数据: ${event.data}');
    
    // 过滤掉自己发送的消息（不显示通知）
    if (senderUid != null) {
      final currentUserId = WebSocketManager.instance.currentUserId;
      debugPrint('🔔 当前用户ID: $currentUserId, 发送者ID: $senderUid');
      if (currentUserId != null && senderUid == currentUserId) {
        debugPrint('🔔 跳过自己发送的消息通知');
        return;
      }
    }
    
    if (conversationId != null) {
      NotificationService().showMessageNotification(
        conversationId: conversationId,
        title: senderName,
        body: content,
      );
    } else {
      debugPrint('⚠️ 无法显示通知：conversationId 为空');
    }
  }
  
  /// 显示好友请求通知
  void _showFriendRequestNotification(WsMessageEvent event) {
    final senderName = event.data['sender_name'] as String? ?? '用户';
    final requestId = event.data['request_id'] as String?;
    
    debugPrint('🔔 准备显示好友请求通知: senderName=$senderName, requestId=$requestId');
    
    if (requestId != null) {
      debugPrint('📬 调用 NotificationService.showMessageNotification');
      NotificationService().showMessageNotification(
        conversationId: 'friend_request_$requestId',
        title: '好友请求',
        body: '$senderName 想添加你为好友',
      ).then((_) {
        debugPrint('✅ 好友请求通知调用完成');
      }).catchError((e) {
        debugPrint('❌ 好友请求通知失败: $e');
      });
    } else {
      debugPrint('⚠️ 无法显示通知：requestId 为空');
    }
  }
  
  /// 显示好友自动接受通知（双向请求）
  void _showFriendAutoAcceptedNotification(WsMessageEvent event) {
    final friendName = event.data['friend_name'] as String? ?? '用户';
    final requestId = event.data['request_id'] as String?;
    
    debugPrint('🔔 准备显示好友自动接受通知: friendName=$friendName, requestId=$requestId');
    
    // 显示通知
    NotificationService().showMessageNotification(
      conversationId: 'friend_auto_accepted_${requestId ?? DateTime.now().millisecondsSinceEpoch}',
      title: '好友已添加',
      body: '你与 $friendName 已成为好友',
    );
  }
  
  WsMessageType _parseType(String? type) {
    switch (type) {
      case 'message':
        return WsMessageType.message;
      case 'message_ack':
        return WsMessageType.messageAck;
      case 'read_ack':
        return WsMessageType.readAck;
      case 'pong':
        return WsMessageType.pong;
      case 'friend_request':
        return WsMessageType.friendRequest;
      case 'friend_auto_accepted':
        return WsMessageType.friendAutoAccepted;
      default:
        return WsMessageType.unknown;
    }
  }
}