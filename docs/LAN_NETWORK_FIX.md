# iOS/macOS 网络权限修复

## ❌ 问题

```
SocketException: Connection failed (OS Error: Operation not permitted, errno = 1)
address = 192.168.1.13, port = 8080
```

**原因**: iOS/macOS 禁止应用访问局域网地址（192.168.x.x）

---

## ✅ 解决方案

### 1. 添加局域网地址到 Info.plist

**iOS** (`ios/Runner/Info.plist`):
```xml
<key>NSExceptionDomains</key>
<dict>
    <!-- 其他配置... -->
    
    <!-- 添加局域网地址 -->
    <key>192.168.1.13</key>
    <dict>
        <key>NSExceptionAllowsInsecureHTTPLoads</key>
        <true/>
    </dict>
</dict>
```

**macOS** (`macos/Runner/Info.plist`):
添加相同的配置

### 2. 添加本地网络权限描述（iOS 14+）

```xml
<key>NSLocalNetworkUsageDescription</key>
<string>AIMessage 需要访问本地网络以连接到开发服务器</string>
```

---

## 🔧 完整配置

### iOS Info.plist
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
        <key>192.168.1.13</key>
        <dict>
            <key>NSExceptionAllowsInsecureHTTPLoads</key>
            <true/>
        </dict>
    </dict>
</dict>
<key>NSLocalNetworkUsageDescription</key>
<string>AIMessage 需要访问本地网络以连接到开发服务器</string>
```

---

## 📱 使用步骤

### 1. 清理并重新构建

```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter clean
flutter pub get
```

### 2. 重新运行应用

```bash
flutter run
```

### 3. 授权提示（iOS 14+）

首次运行时，iOS 会弹出提示：
```
"AIMessage" would like to find and connect to devices on your local network.
```

**点击"允许"** 即可。

---

## ⚠️ 注意事项

### 1. iOS 权限
- iOS 14+ 会弹出本地网络权限提示
- 必须点击"允许"才能访问局域网
- 如果拒绝，需要在 设置 → AIMessage 中重新授权

### 2. macOS 权限
- macOS 首次运行会提示网络权限
- 需要在"系统设置" → "隐私与安全"中授权

### 3. 重新安装
如果仍然无法连接：
1. 完全删除应用
2. 重启设备
3. 重新安装

---

## 🎯 验证步骤

### 1. 检查后端
```bash
# 在电脑上运行
curl http://192.168.1.13:8080/health
# 应该返回: {"status":"ok",...}
```

### 2. 检查设备网络
确保设备和服务器在同一局域网：
- 服务器 IP: 192.168.1.13
- 设备 IP: 192.168.1.xxx

### 3. 运行应用
```bash
flutter run
# 查看控制台输出:
# API Base URL: http://192.168.1.13:8080
```

---

## 📝 已修改文件

- ✅ `ios/Runner/Info.plist` - 添加 192.168.1.13 权限
- ✅ `macos/Runner/Info.plist` - 添加 192.168.1.13 权限
- ✅ 添加 NSLocalNetworkUsageDescription

---

## 下一步

```bash
# 1. 清理
flutter clean

# 2. 重新获取依赖
flutter pub get

# 3. 运行
flutter run

# 4. 授权本地网络访问（弹出提示时点击"允许"）
```