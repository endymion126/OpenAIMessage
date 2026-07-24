# 鸿蒙系统网络调试指南

## 📋 已确认

- ✅ 手机浏览器可以访问 `http://192.168.1.13:8080/health`
- ✅ 应用信息中网络权限已全部开启
- ✅ 后台数据已开启
- ✅ 电池优化已关闭
- ❌ Flutter 应用仍然无法连接

---

## 🔍 问题分析

鸿蒙系统 4.2.0 对 Flutter 应用的网络限制可能更严格，需要进一步调试。

---

## 🛠️ 调试步骤

### 步骤 1: 查看详细错误日志

```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter run --verbose
```

观察输出，找到完整的错误堆栈。

---

### 步骤 2: 使用 adb logcat 查看系统日志

```bash
# 在另一个终端窗口运行
adb logcat | grep -E "DioException|SocketException|AIMessage|Network"
```

查看鸿蒙系统的网络拦截日志。

---

### 步骤 3: 测试模拟器

如果模拟器可以正常连接，说明是鸿蒙系统的问题。

```bash
# 1. 启动 Android 模拟器
flutter emulators

# 2. 修改 .env 为模拟器地址
echo "API_BASE_URL=http://10.0.2.2:8080" > .env
echo "WS_URL=ws://10.0.2.2:8080/ws" >> .env

# 3. 运行
flutter run
```

---

## 🔧 可能的解决方案

### 方案 1: 添加更多网络安全配置

尝试在 `network_security_config.xml` 中添加更宽松的配置：

```xml
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <!-- 完全允许明文流量 -->
    <base-config cleartextTrafficPermitted="true">
        <trust-anchors>
            <certificates src="system" />
            <certificates src="user" />
        </trust-anchors>
    </base-config>
    
    <!-- 全局配置 -->
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="true">192.168.1.13</domain>
        <domain includeSubdomains="true">localhost</domain>
        <domain includeSubdomains="true">10.0.2.2</domain>
        <domain includeSubdomains="true">127.0.0.1</domain>
    </domain-config>
</network-security-config>
```

---

### 方案 2: 使用抓包工具调试

使用 Charles 或 Proxyman 抓包，查看：
- 应用是否真的发出了请求
- 鸿蒙系统是否拦截了请求
- 具体的错误响应

---

### 方案 3: 测试 HTTPS

鸿蒙系统可能对 HTTPS 更友好：

#### 后端配置 HTTPS（临时测试）

```bash
# 使用 ngrok 暴露本地服务
ngrok http 8080

# 会得到一个 HTTPS 地址，如：
# https://xxxx-xxx-xxx-xxx.ngrok.io

# 修改 .env
API_BASE_URL=https://xxxx-xxx-xxx-xxx.ngrok.io
```

---

### 方案 4: 检查鸿蒙系统版本限制

鸿蒙系统可能在不同版本有不同的网络策略：

- 检查是否有"纯净模式"或"安全模式"
- 检查是否有"应用安装限制"
- 检查是否需要签名验证

---

## 📱 鸿蒙系统特殊设置

### 检查以下设置

#### 1. 纯净模式
- 设置 → 应用 → 纯净模式
- 如果开启，尝试关闭

#### 2. 应用安装权限
- 设置 → 安全 → 应用安装
- 确保"允许安装未知来源应用"

#### 3. 网络安全中心
- 设置 → 安全 → 网络安全中心
- 检查是否有拦截记录

#### 4. 开发者选项
- 设置 → 系统 → 开发者选项
- 检查是否有网络相关限制

---

## 🎯 推荐调试流程

### 1. 先用模拟器测试
```bash
# 如果模拟器可以，说明是鸿蒙系统问题
flutter emulators --launch <emulator_id>
flutter run
```

### 2. 查看详细日志
```bash
flutter run --verbose
adb logcat | grep -E "Network|Socket"
```

### 3. 尝试 HTTPS
使用 ngrok 提供 HTTPS 地址。

---

## 📝 日志收集

运行调试脚本：

```bash
/Users/endymionyang/Documents/Codex/AIMessage/scripts/harmonyos_debug.sh
```

日志会保存到 `/tmp/flutter_debug.log`

---

## ⚠️ 如果所有方法都不行

### 最终方案：使用模拟器开发

鸿蒙系统的网络限制可能无法完全绕过，建议：
1. 使用 Android 模拟器进行开发
2. 使用真机测试时，通过 USB 连接
3. 生产环境使用 HTTPS

---

## 下一步

**运行调试脚本查看详细日志**：

```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter run --verbose 2>&1 | tee /tmp/flutter_debug.log
```

观察完整的错误堆栈，找出具体原因。