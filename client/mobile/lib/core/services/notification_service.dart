/// 本地通知服务
/// 
/// 负责 App 在后台时显示消息通知
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 通知服务
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = 
      FlutterLocalNotificationsPlugin();
  
  bool _initialized = false;

  /// 初始化通知服务
  Future<void> initialize() async {
    if (_initialized) return;
    
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    
    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
    
    _initialized = true;
    debugPrint('✅ 通知服务初始化完成');
  }

  /// 请求通知权限（Android 13+）
  Future<bool> requestPermission() async {
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return true;
  }

  /// 显示消息通知
  Future<void> showMessageNotification({
    required String conversationId,
    required String title,
    required String body,
    String? senderName,
  }) async {
    debugPrint('📬 准备显示通知: title=$title, body=$body, conversationId=$conversationId');
    debugPrint('📬 通知服务是否初始化: $_initialized');
    
    final androidDetails = AndroidNotificationDetails(
      'messages',
      '消息通知',
      channelDescription: '接收新消息时通知',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
      // 前台通知配置
      playSound: true,
      enableVibration: true,
      // 设置为高优先级通知，前台也能显示
      category: AndroidNotificationCategory.message,
      visibility: NotificationVisibility.public,
    );
    
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    // 使用 conversationId 作为通知 ID，方便点击后跳转
    final notificationId = conversationId.hashCode;
    
    try {
      await _notifications.show(
        notificationId,
        title,
        body,
        details,
        payload: conversationId,
      );
      debugPrint('✅ 通知显示成功: $notificationId');
    } catch (e) {
      debugPrint('❌ 通知显示失败: $e');
    }
  }

  /// 取消指定会话的通知
  Future<void> cancelNotification(String conversationId) async {
    final notificationId = conversationId.hashCode;
    await _notifications.cancel(notificationId);
  }

  /// 取消所有通知
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  /// 点击通知的回调
  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;
    
    debugPrint('👆 点击通知，payload: $payload');
    
    // 检查是否为好友请求通知
    if (payload.startsWith('friend_request_')) {
      debugPrint('👆 跳转到好友请求页面');
      NavigationHelper.navigateToFriendRequests?.call();
    } else if (payload.startsWith('friend_auto_accepted_')) {
      // 好友自动接受，跳转到好友列表
      debugPrint('👆 跳转到好友列表');
      NavigationHelper.navigateToFriendRequests?.call();
    } else {
      // 跳转到会话页面
      debugPrint('👆 跳转到会话: $payload');
      NavigationHelper.navigateToConversation?.call(payload);
    }
  }
}

/// 导航辅助类
class NavigationHelper {
  static Function(String)? navigateToConversation;
  static Function()? navigateToFriendRequests;
  
  static void setNavigator(Function(String) navigator) {
    navigateToConversation = navigator;
  }
  
  static void setFriendRequestsNavigator(Function() navigator) {
    navigateToFriendRequests = navigator;
  }
}

/// Provider
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});