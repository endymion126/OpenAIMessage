# 📱 Android 网络权限完整解决方案

## ✅ 确认网络正常

手机浏览器可以访问 `http://192.168.1.13:8080/health`，说明：
- ✅ 后端服务器正常
- ✅ 网络连接正常
- ❌ Flutter 应用没有网络权限

---

## 🔧 解决方案

### 步骤 1: 完全卸载应用

**在手机上**:
1. 长按应用图标
2. 选择"卸载"或"删除"
3. 完全删除应用

---

### 步骤 2: 清理并重新构建

```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile

# 1. 完全清理
flutter clean
rm -rf build/
rm -rf .dart_tool/
rm -rf android/.gradle/
rm -rf android/app/build/

# 2. 重新获取依赖
flutter pub get

# 3. 清理 Gradle 缓存
cd android
./gradlew clean
cd ..

# 4. 重新运行
flutter run
```

---

### 步骤 3: 授权限（重要）

首次运行时，Android 会提示：

```
"AIMessage" wants to access photos, media and files on your device
```

**必须点击"允许"**

---

## 📝 已配置内容

### 1. AndroidManifest.xml
```xml
android:usesCleartextTraffic="true"
android:networkSecurityConfig="@xml/network_security_config"
```

### 2. network_security_config.xml
```xml
<network-security-config>
    <base-config cleartextTrafficPermitted="true">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
    
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="true">192.168.1.13</domain>
    </domain-config>
</network-security-config>
```

### 3. 网络权限
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
```

---

## ⚠️ 关键步骤

### 1. 完全卸载旧应用
- 不要只是覆盖安装
- 必须完全卸载

### 2. 清理所有缓存
```bash
flutter clean
rm -rf build/ android/.gradle/ android/app/build/
```

### 3. 重新构建
```bash
flutter run
```

### 4. 授权网络权限
- 首次运行时点击"允许"

---

## 🔍 验证配置

### 检查配置文件
```bash
# 检查 .env
cat .env
# 应该显示: API_BASE_URL=http://192.168.1.13:8080

# 检查 AndroidManifest
cat android/app/src/main/AndroidManifest.xml | grep -A2 "usesCleartextTraffic"
# 应该显示: android:usesCleartextTraffic="true"

# 检查网络安全配置
cat android/app/src/main/res/xml/network_security_config.xml
# 应该包含: <domain includeSubdomains="true">192.168.1.13</domain>
```

---

## 🎯 完整操作步骤

```bash
# 1. 进入项目目录
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile

# 2. 完全清理
flutter clean
rm -rf build/ .dart_tool/ android/.gradle/ android/app/build/

# 3. 重新获取依赖
flutter pub get

# 4. 清理 Gradle
cd android && ./gradlew clean && cd ..

# 5. 运行应用（会重新安装）
flutter run

# 6. 在手机上授权网络权限（弹出提示时点击"允许"）
```

---

## 📱 如果还是不行

### 方案 A: 使用模拟器
```bash
# 1. 启动 Android 模拟器
flutter emulators

# 2. 修改 .env 为本地地址
# API_BASE_URL=http://10.0.2.2:8080  # Android 模拟器专用

# 3. 运行
flutter run
```

### 方案 B: 检查手机设置
- 设置 → 应用 → AIMessage → 权限
- 确保网络权限已开启

---

## 下一步

**完全卸载应用，然后重新安装**：

```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter clean
rm -rf build/ .dart_tool/ android/.gradle/ android/app/build/
flutter pub get
cd android && ./gradlew clean && cd ..
flutter run
```

**首次运行时点击"允许"网络权限！**