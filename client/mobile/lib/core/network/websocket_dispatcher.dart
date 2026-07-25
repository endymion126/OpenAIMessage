/// WebSocket 消息分发器
/// 
/// 全局单例，负责接收 WebSocket 消息并分发到各个订阅者
/// 解决多页面订阅冲突问题
import 'dart:async';
import 'package:flutter/material.dart';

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

/// 通知队列项（用于去重和合并）
class _NotificationItem {
  final String conversationId;
  final String title;
  final List<String> messages;
  final DateTime timestamp;
  
  _NotificationItem({
    required this.conversationId,
    required this.title,
    required this.messages,
    required this.timestamp,
  });
}

/// WebSocket 消息分发器
class WebSocketDispatcher {
  static WebSocketDispatcher? _instance;
  
  final _controller = StreamController<WsMessageEvent>.broadcast();
  StreamSubscription? _wsSubscription;
  bool _isInBackground = true; // 默认为后台，避免前台时误显示通知
  
  // 通知去重相关
  final Map<String, _NotificationItem> _pendingNotifications = {};
  Timer? _notificationDebounceTimer;
  static const Duration _notificationDebounceDelay = Duration(seconds: 2);
  
  WebSocketDispatcher._();
  
  static WebSocketDispatcher get instance {
    _instance ??= WebSocketDispatcher._();
    return _instance!;
  }
  
  /// 消息流（广播模式，支持多个监听者）
  Stream<WsMessageEvent> get stream => _controller.stream;
  
  /// 检查 App 是否真的在后台
  bool _isAppInBackground() {
    // 使用 WidgetsBinding 检查 App 状态
    final binding = WidgetsBinding.instance;
    if (binding != null) {
      final lifecycleState = binding.lifecycleState;
      return lifecycleState == AppLifecycleState.paused ||
             lifecycleState == AppLifecycleState.detached ||
             lifecycleState == null;
    }
    // 如果无法获取状态，使用保存的状态
    return _isInBackground;
  }
  
  /// 设置前后台状态
  /// 
  /// true: 应用在后台，需要显示通知
  /// false: 应用在前台，不显示通知
  set isInBackground(bool value) {
    _isInBackground = value;
    debugPrint('🔔 WebSocketDispatcher 前后台状态: ${value ? "后台" : "前台"}');
  }
  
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
      
      // 消息通知（仅在后台时显示）
      final shouldShowNotification = _isAppInBackground();
      debugPrint('🔔 是否显示通知: $shouldShowNotification (lifecycleState: ${WidgetsBinding.instance?.lifecycleState})');
      
      if (type == WsMessageType.message && shouldShowNotification) {
        _queueNotification(event);
      }
      
      // 好友请求始终显示通知（后台时）
      if (type == WsMessageType.friendRequest && shouldShowNotification) {
        _showFriendRequestNotification(event);
      }
      
      // 好友自动接受（双向请求）（后台时）
      if (type == WsMessageType.friendAutoAccepted && shouldShowNotification) {
        _showFriendAutoAcceptedNotification(event);
      }
    });
    debugPrint('✅ WebSocketDispatcher 启动完成');
  }
  
  /// 停止分发器
  void stop() {
    _wsSubscription?.cancel();
    _wsSubscription = null;
    _notificationDebounceTimer?.cancel();
  }
  
  /// 将消息加入通知队列（用于去重和合并）
  void _queueNotification(WsMessageEvent event) {
    final conversationId = event.conversationId;
    if (conversationId == null) return;
    
    // 过滤掉自己发送的消息
    final senderUid = event.data['sender_uid'] as String?;
    if (senderUid != null) {
      final currentUserId = WebSocketManager.instance.currentUserId;
      if (currentUserId != null && senderUid == currentUserId) {
        debugPrint('🔔 跳过自己发送的消息通知');
        return;
      }
    }
    
    // 获取发送者名称和消息内容
    final senderName = event.data['sender_name'] as String? ?? '用户';
    final body = event.data['body'] as Map<String, dynamic>?;
    final content = body?['content'] as String? ?? '新消息';
    
    // 判断是否是群聊
    final conversationType = event.data['conversation_type'] as String?;
    final groupName = event.data['group_name'] as String?;
    
    // 构建标题（群聊显示"群名: 发送者"）
    final title = (conversationType == 'group' && groupName != null)
        ? '$groupName: $senderName'
        : senderName;
    
    // 加入队列
    final existing = _pendingNotifications[conversationId];
    if (existing != null) {
      // 合并消息
      existing.messages.add(content);
      _pendingNotifications[conversationId] = _NotificationItem(
        conversationId: conversationId,
        title: title,
        messages: existing.messages,
        timestamp: DateTime.now(),
      );
    } else {
      _pendingNotifications[conversationId] = _NotificationItem(
        conversationId: conversationId,
        title: title,
        messages: [content],
        timestamp: DateTime.now(),
      );
    }
    
    // 重置防抖定时器
    _notificationDebounceTimer?.cancel();
    _notificationDebounceTimer = Timer(_notificationDebounceDelay, () {
      _flushNotifications();
    });
  }
  
  /// 批量发送通知
  void _flushNotifications() {
    if (_pendingNotifications.isEmpty) return;
    
    debugPrint('📬 批量发送 ${_pendingNotifications.length} 个通知');
    
    for (final item in _pendingNotifications.values) {
      String body;
      if (item.messages.length == 1) {
        body = item.messages.first;
      } else {
        body = '[${item.messages.length}条] ${item.messages.last}';
      }
      
      NotificationService().showMessageNotification(
        conversationId: item.conversationId,
        title: item.title,
        body: body,
      );
    }
    
    _pendingNotifications.clear();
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