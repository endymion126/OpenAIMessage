# ⚠️ 重要：必须完全卸载旧应用

## 📱 问题原因

Android 网络安全配置只在**全新安装**时生效，覆盖安装不会更新权限。

---

## ✅ 解决步骤

### 1. 在手机上完全卸载应用

**Android 手机**:
1. 长按 "AIMessage" 应用图标
2. 选择 "卸载" 或 "删除"
3. 确认删除

---

### 2. 运行清理脚本

```bash
/Users/endymionyang/Documents/Codex/AIMessage/scripts/clean_rebuild.sh
```

---

### 3. 或手动清理

```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile

# 清理 Flutter
flutter clean

# 删除缓存
rm -rf build/ .dart_tool/ android/.gradle/ android/app/build/

# 重新获取依赖
flutter pub get

# 清理 Gradle
cd android && ./gradlew clean && cd ..

# 运行应用
flutter run
```

---

## 🔑 关键步骤

### ⚠️ 必须完全卸载
- 不要只是覆盖安装
- 必须完全删除应用
- 网络安全配置才会生效

### ⚠️ 必须清理缓存
- `flutter clean`
- 删除 `build/`、`.dart_tool/`、`android/.gradle/`

### ⚠️ 首次运行授权
- 应用启动时会弹出权限请求
- **必须点击"允许"**

---

## 📝 当前配置

### .env
```
API_BASE_URL=http://192.168.1.13:8080
WS_URL=ws://192.168.1.13:8080/ws
```

### AndroidManifest.xml
```xml
android:usesCleartextTraffic="true"
android:networkSecurityConfig="@xml/network_security_config"
```

### network_security_config.xml
```xml
<domain includeSubdomains="true">192.168.1.13</domain>
```

---

## ✅ 验证步骤

### 1. 检查配置
```bash
# 检查 .env
cat .env
# 应该显示: API_BASE_URL=http://192.168.1.13:8080

# 检查网络安全配置
cat android/app/src/main/res/xml/network_security_config.xml | grep "192.168.1.13"
```

### 2. 查看应用日志
```bash
flutter run

# 观察控制台输出
# API Base URL: http://192.168.1.13:8080
# Request: POST http://192.168.1.13:8080/v1/auth/send-code
```

---

## 下一步

**现在立即执行**：

1. **在手机上完全卸载旧应用**
2. **运行清理脚本**：
   ```bash
   /Users/endymionyang/Documents/Codex/AIMessage/scripts/clean_rebuild.sh
   ```

**必须完全卸载才能生效！**