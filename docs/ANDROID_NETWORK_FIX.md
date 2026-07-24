# Android 网络安全配置修复

## ❌ 问题

```
SocketException: Connection failed (OS Error: Operation not permitted, errno = 1)
address = 192.168.1.13, port = 8080
```

**原因**: Android 9+ 默认禁止明文 HTTP 流量

---

## ✅ 解决方案

### 1. 创建网络安全配置文件

**文件**: `android/app/src/main/res/xml/network_security_config.xml`

```xml
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <!-- 允许所有明文流量（开发模式） -->
    <base-config cleartextTrafficPermitted="true">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
    
    <!-- 特定域名配置 -->
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="true">localhost</domain>
        <domain includeSubdomains="true">127.0.0.1</domain>
        <domain includeSubdomains="true">192.168.1.13</domain>
    </domain-config>
</network-security-config>
```

### 2. 修改 AndroidManifest.xml

添加：
```xml
android:usesCleartextTraffic="true"
android:networkSecurityConfig="@xml/network_security_config"
```

---

## 🔧 完整配置

### AndroidManifest.xml

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.example.aimessage">
    
    <!-- 网络权限 -->
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    
    <application
        android:label="AIMessage"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:usesCleartextTraffic="true"
        android:networkSecurityConfig="@xml/network_security_config">
        
        <activity android:name=".MainActivity" ...>
            ...
        </activity>
    </application>
</manifest>
```

---

## 📱 使用步骤

### 1. 清理并重新构建

```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter clean
flutter pub get
```

### 2. 运行 Android 应用

```bash
flutter run
```

---

## ⚠️ 注意事项

### 1. 生产环境
生产环境应该：
- 使用 HTTPS
- 限制明文流量域名
- 移除 `usesCleartextTraffic="true"`

### 2. 安全配置示例（生产）

```xml
<network-security-config>
    <domain-config cleartextTrafficPermitted="false">
        <domain includeSubdomains="true">your-domain.com</domain>
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </domain-config>
</network-security-config>
```

---

## 📝 已修改文件

- ✅ `android/app/src/main/res/xml/network_security_config.xml` - 新建
- ✅ `android/app/src/main/AndroidManifest.xml` - 添加网络配置

---

## 验证

### 1. 检查配置
```bash
cat android/app/src/main/res/xml/network_security_config.xml
cat android/app/src/main/AndroidManifest.xml
```

### 2. 运行应用
```bash
flutter run

# 应该能成功连接到 http://192.168.1.13:8080
```

---

## 下一步

```bash
# 清理
flutter clean

# 重新运行
flutter run
```