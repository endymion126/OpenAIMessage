# 🎯 快速解决方案

## 问题
设备无法连接到 192.168.1.13:8080

---

## ✅ 推荐方案: 使用模拟器或 USB 调试

### 方案 1: 使用模拟器（最简单）

#### 1. 启动模拟器
```bash
# iOS 模拟器
open -a Simulator

# Android 模拟器
flutter emulators --launch <emulator_id>
```

#### 2. 已修改配置为本地地址
```
API_BASE_URL=http://127.0.0.1:8080
WS_URL=ws://127.0.0.1:8080/ws
```

#### 3. 运行应用
```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter run
```

---

### 方案 2: 使用 USB 调试（推荐）

#### 1. 连接设备
- Android: USB 连接 + 开启开发者模式
- iOS: USB 连接 + 信任电脑

#### 2. 运行应用
```bash
flutter run

# Flutter 会自动处理网络连接
```

---

## 🔧 已修改配置

**`.env` 文件已改为**:
```
API_BASE_URL=http://127.0.0.1:8080
WS_URL=ws://127.0.0.1:8080/ws
```

这样：
- ✅ 模拟器可以正常连接
- ✅ USB 调试可以正常工作
- ✅ 无需网络配置

---

## 下一步

```bash
# 1. 清理并重新运行
flutter clean
flutter pub get
flutter run

# 应用会自动连接到 127.0.0.1:8080
```

---

**使用模拟器或 USB 调试，避免网络问题！**