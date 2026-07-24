# WebSocket 稳定性方案

## 问题背景

### 现象
- USB 调试时：WebSocket 稳定，通知正常
- 断开 USB 后：WebSocket 不稳定，通知可能丢失

### 原因
Android 系统在应用进入后台时会：
1. 限制网络连接
2. 休眠 CPU
3. 杀死后台进程
4. 限制后台服务

---

## 方案对比

| 方案 | 优点 | 缺点 | 适用场景 |
|------|------|------|----------|
| **1. 前台服务** | WebSocket 稳定，实时性好 | 耗电，需要权限提示 | 高实时性 IM 应用 |
| **2. FCM 推送** | 系统级稳定，省电 | 需要服务器支持，延迟 | 一般 IM 应用 |
| **3. WorkManager 轮询** | 简单，兼容性好 | 延迟高，不实时 | 低频消息应用 |
| **4. 厂商推送通道** | 国内稳定，省电 | 适配复杂，需要各厂商账号 | 国内 IM 应用 |

---

## 推荐方案：前台服务 + FCM 推送（双保险）

### 第一阶段：前台服务（保 WebSocket）

#### 实现方式
- 使用 Android 前台服务保持 WebSocket 连接
- 显示常驻通知（用户可见）
- 系统不会杀进程

#### 需要添加
```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_DATA_SYNC" />
```

#### 用户体验
- 通知栏显示"AIMessage 正在运行"
- 用户可以关闭通知（会断开 WebSocket）
- 耗电增加约 5-10%

#### 实现步骤
1. 添加 Android 权限
2. 创建 Flutter 前台服务插件
3. 在 WebSocket 连接时启动服务
4. 显示常驻通知
5. 用户退出时停止服务

#### 工作量
约 2-3 小时

---

### 第二阶段：FCM 推送（兜底）

#### 实现方式
- 用户离线时，服务器通过 FCM 推送
- 前台服务被杀时，FCM 唤醒应用
- 支持通知渠道

#### 需要添加
- Firebase 项目配置
- 后端 FCM 推送逻辑
- 前端 FCM 接收处理

#### 实现步骤
1. 创建 Firebase 项目
2. 添加 google-services.json
3. 后端集成 FCM SDK
4. 实现推送逻辑
5. 前端处理推送

#### 工作量
约 4-6 小时

---

## 实施计划

### 第一步：前台服务（立即）
- 解决当前问题
- 保证 WebSocket 稳定
- 实现相对简单

### 第二步：FCM 推送（后续）
- 提供兜底方案
- 更省电
- 更稳定

---

## 技术细节

### 前台服务实现

#### Android 原生代码（Kotlin）

```kotlin
class WebSocketService : Service() {
    private val CHANNEL_ID = "websocket_service"
    
    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForeground(1, createNotification())
    }
    
    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "WebSocket 服务",
            NotificationManager.IMPORTANCE_LOW
        )
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }
    
    private fun createNotification(): Notification {
        return Notification.Builder(this, CHANNEL_ID)
            .setContentTitle("AIMessage")
            .setContentText("正在运行")
            .setSmallIcon(R.mipmap.ic_launcher)
            .build()
    }
    
    override fun onBind(intent: Intent?): IBinder? = null
}
```

#### Flutter 集成

```dart
// 启动前台服务
Future<void> startForegroundService() async {
  final platform = MethodChannel('com.example.aimessage/service');
  await platform.invokeMethod('startForegroundService');
}

// 停止前台服务
Future<void> stopForegroundService() async {
  final platform = MethodChannel('com.example.aimessage/service');
  await platform.invokeMethod('stopForegroundService');
}
```

---

### FCM 推送实现

#### 后端推送逻辑

```go
func SendFCMNotification(userID string, message string) error {
    // 获取用户的 FCM token
    token, err := getFCMToken(userID)
    if err != nil {
        return err
    }
    
    // 发送 FCM 消息
    msg := firebase.MessagingMessage{
        Token: token,
        Notification: &firebase.MessagingNotification{
            Title: "AIMessage",
            Body:  message,
        },
        Data: map[string]string{
            "type": "message",
            "conversation_id": "...",
        },
    }
    
    _, err = fcmClient.Send(ctx, &msg)
    return err
}
```

#### Flutter 接收处理

```dart
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  // 前台收到消息
  final notification = message.notification;
  NotificationService().showMessageNotification(
    title: notification?.title ?? '新消息',
    body: notification?.body ?? '',
  );
});

FirebaseMessaging.onBackgroundMessage.listen((RemoteMessage message) {
  // 后台收到消息
  // 系统自动显示通知
});
```

---

## 参考资料

- [Android 前台服务文档](https://developer.android.com/guide/components/services)
- [Firebase Cloud Messaging 文档](https://firebase.google.com/docs/cloud-messaging)
- [Flutter local_notifications 插件](https://pub.dev/packages/flutter_local_notifications)
- [flutter_background_service 插件](https://pub.dev/packages/flutter_background_service)