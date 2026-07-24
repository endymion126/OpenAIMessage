# iOS/macOS 网络连接问题修复

## ❌ 问题

```
DioException [connection error]: Connection failed
Error: SocketException: Connection failed (OS Error: Operation not permitted, errno = 1)
```

**原因**: iOS/macOS 安全限制，禁止应用访问 localhost

---

## ✅ 解决方案

### 1. 使用 127.0.0.1 替代 localhost

修改 `lib/core/network/api_client.dart`:
```dart
baseUrl: 'http://127.0.0.1:8080'  // 不要用 localhost
```

修改 `lib/core/network/websocket_manager.dart`:
```dart
defaultValue: 'ws://127.0.0.1:8080/ws'  // 不要用 localhost
```

### 2. 配置 Info.plist

#### iOS (`ios/Runner/Info.plist`)
添加：
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
    <key>NSExceptionDomains</key>
    <dict>
        <key>localhost</key>
        <dict>
            <key>NSExceptionAllowsInsecureHTTPLoads</key>
            <true/>
        </dict>
        <key>127.0.0.1</key>
        <dict>
            <key>NSExceptionAllowsInsecureHTTPLoads</key>
            <true/>
        </dict>
    </dict>
</dict>
```

#### macOS (`macos/Runner/Info.plist`)
添加相同的配置

---

## 🔧 测试连接

### 验证后端
```bash
curl http://127.0.0.1:8080/health
# 应该返回：{"status":"ok","time":"...","version":"0.1.0"}
```

### 验证前端
```bash
cd client/mobile
flutter run

# 在应用中测试：
# 1. 输入手机号
# 2. 点击"获取验证码"
# 3. 应该成功跳转并显示验证码
```

---

## 📱 各平台差异

### iOS/macOS
- ✅ 需要配置 Info.plist
- ✅ 需要使用 127.0.0.1
- ✅ 需要允许 HTTP（非 HTTPS）

### Android
- ✅ 默认允许
- ✅ 可以使用 localhost 或 127.0.0.1
- ⚠️ Android 9+ 需要网络安全配置

### Web
- ✅ 无限制
- ✅ 可以使用 localhost 或 127.0.0.1

---

## 🎯 最佳实践

### 开发环境
```dart
// 使用 127.0.0.1
const baseUrl = 'http://127.0.0.1:8080';
const wsUrl = 'ws://127.0.0.1:8080/ws';
```

### 生产环境
```dart
// 使用环境变量
const baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://api.yourapp.com',
);
const wsUrl = String.fromEnvironment(
  'WS_URL',
  defaultValue: 'wss://api.yourapp.com/ws',
);
```

---

## ✅ 修复完成

修改文件：
- ✅ `ios/Runner/Info.plist` - 添加网络安全配置
- ✅ `macos/Runner/Info.plist` - 添加网络安全配置
- ✅ `lib/core/network/api_client.dart` - 改用 127.0.0.1
- ✅ `lib/core/network/websocket_manager.dart` - 改用 127.0.0.1

---

## 下一步

重新启动应用：
```bash
cd client/mobile
flutter clean
flutter pub get
flutter run
```

现在应该可以正常连接后端了！