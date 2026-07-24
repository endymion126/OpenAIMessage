# 前端开发指南

## 启动应用

### 1. 安装依赖
```bash
flutter pub get
```

### 2. 生成代码（如果修改了模型）
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 3. 启动应用
```bash
# 开发模式（连接本地后端）
flutter run

# 指定设备
flutter run -d chrome    # Web
flutter run -d iPhone    # iOS
flutter run -d android   # Android

# 生产模式
flutter build apk        # Android APK
flutter build ios        # iOS App
```

---

## 配置

### API 地址
默认连接: `http://localhost:8080`

修改方式:
```bash
flutter run --dart-define=API_BASE_URL=http://your-server:8080
```

### WebSocket 地址
默认连接: `ws://localhost:8080/ws`

---

## 测试流程

### 1. 登录
- 手机号: 任意 11 位数字（如 13900139000）
- 点击"获取验证码"
- 后端返回验证码（查看控制台或网络请求）
- 输入验证码登录

### 2. 会话列表
- 登录后自动跳转到会话列表
- 下拉刷新
- 点击会话进入聊天

### 3. 发送消息
- 在聊天页面输入文字
- 点击发送按钮
- 消息实时显示（通过 WebSocket）

---

## 目录结构

```
lib/
├── core/
│   ├── models/          # 数据模型
│   ├── network/         # 网络层
│   ├── state/           # 状态管理
│   └── router/          # 路由
├── features/
│   ├── auth/            # 认证模块
│   ├── chat/            # 聊天模块
│   ├── agents/          # 分身模块
│   ├── moments/         # 轻友圈
│   └── settings/        # 设置
├── shared/
│   ├── theme/           # 主题
│   └── widgets/         # 公共组件
└── main.dart            # 入口
```

---

## 常用命令

```bash
# 代码检查
flutter analyze

# 测试
flutter test

# 代码生成
flutter pub run build_runner build

# 清理
flutter clean

# 查看设备
flutter devices

# 检查环境
flutter doctor
```

---

## 调试技巧

### 1. 查看网络请求
安装 Dio 拦截器查看请求:
```dart
dio.interceptors.add(LogInterceptor());
```

### 2. 查看 WebSocket 状态
监听 connection status:
```dart
WebSocketManager.instance.statusStream.listen((status) {
  print('WebSocket status: $status');
});
```

### 3. 查看状态变化
使用 Provider 的 debug 标签:
```dart
ProviderScope(
  observers: [ProviderLogger()],
  child: MyApp(),
)
```