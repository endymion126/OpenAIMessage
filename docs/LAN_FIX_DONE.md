# ✅ 局域网访问权限修复完成

## 问题

```
SocketException: Connection failed (OS Error: Operation not permitted, errno = 1)
address = 192.168.1.13, port = 8080
```

---

## 修复内容

### 1. iOS Info.plist
添加了：
- `192.168.1.13` 域名例外
- `NSLocalNetworkUsageDescription` 权限描述

### 2. macOS Info.plist
添加了：
- `192.168.1.13` 域名例外

---

## 使用步骤

### 1. 重新运行应用
```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter run
```

### 2. 授权提示
首次运行时，iOS/macOS 会弹出：
```
"AIMessage" would like to find and connect to devices on your local network.
```

**点击"允许"**

---

## 配置文件

### iOS
```xml
<key>192.168.1.13</key>
<dict>
    <key>NSExceptionAllowsInsecureHTTPLoads</key>
    <true/>
</dict>

<key>NSLocalNetworkUsageDescription</key>
<string>AIMessage 需要访问本地网络以连接到开发服务器</string>
```

### macOS
```xml
<key>192.168.1.13</key>
<dict>
    <key>NSExceptionAllowsInsecureHTTPLoads</key>
    <true/>
</dict>
```

---

## 环境配置

`.env`:
```
API_BASE_URL=http://192.168.1.13:8080
WS_URL=ws://192.168.1.13:8080/ws
```

---

## 验证

1. ✅ Info.plist 配置完成
2. ✅ flutter clean 完成
3. ✅ flutter pub get 完成
4. ✅ 代码编译通过

---

## 下一步

运行应用并授权本地网络访问：

```bash
flutter run
```

**首次运行时点击"允许"网络权限提示！**