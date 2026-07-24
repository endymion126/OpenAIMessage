# 鸿蒙4.2 / 安卓 SocketException Operation not permitted 解决方案

## 修复内容

已按照完整解决方案完成以下配置：

### 1. AndroidManifest.xml 网络权限补全
**文件**: `android/app/src/main/AndroidManifest.xml`

新增权限：
- `ACCESS_WIFI_STATE` - WiFi状态访问
- `CHANGE_WIFI_MULTICAST_STATE` - 局域网多播状态
- `NEARBY_WIFI_DEVICES` - 安卓13+局域网访问关键权限
- `uses-feature android.hardware.wifi` - WiFi硬件特性声明

### 2. network_security_config.xml 优化
**文件**: `android/app/src/main/res/xml/network_security_config.xml`

- 移除无效IP段配置（192.168.0.0、10.0.0.0）
- 新增常用局域网IP：192.168.1.100
- 保持明文HTTP流量放行配置

### 3. 依赖管理
**文件**: `pubspec.yaml`

新增 `permission_handler: ^11.0.1` 用于运行时权限申请

### 4. 权限申请工具类
**文件**: `lib/core/utils/permission_helper.dart`

提供方法：
- `requestLanPermission()` - 申请局域网访问权限
- `requestAllNetworkPermissions()` - 申请所有网络权限
- `checkPermissionStatus()` - 检查权限状态

### 5. Dio 网络配置类
**文件**: `lib/core/network/dio_config.dart`

- 关闭SSL证书校验（本地HTTP服务）
- 配置合理的超时时间
- 添加日志拦截器（调试模式）

## 使用示例

### 1. App启动时申请权限

```dart
import 'package:flutter/material.dart';
import 'core/utils/permission_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 申请局域网权限（安卓13+必须）
  final hasPermission = await PermissionHelper.requestLanPermission();
  
  if (!hasPermission) {
    debugPrint('⚠️ 缺少局域网权限，部分功能可能受限');
  }
  
  runApp(const AIMessageApp());
}
```

### 2. 使用配置好的Dio实例

```dart
import 'core/network/dio_config.dart';

final dio = DioConfig.createDio();

// 发起请求
try {
  final response = await dio.get('http://192.168.1.13:8080/api/v1/user/profile');
  print(response.data);
} catch (e) {
  print('请求失败: $e');
}
```

### 3. WebSocket长连接场景

```dart
final wsDio = DioConfig.createWebSocketReadyDio();
// 30秒接收超时，适合WebSocket长连接
```

## 鸿蒙系统额外配置

### 1. 关闭纯净模式
设置 → 系统和更新 → 纯净模式 → **关闭**

### 2. 手动开启APP联网权限
设置 → 应用 → AIMessage → 流量管理
- 开启：WLAN、移动数据
- 关闭：省流量、流量限制、后台网络限制

### 3. 关闭WLAN网络隔离
设置 → WLAN → 更多WLAN设置 → 关闭「WLAN网络隔离」

## 排查清单

如果仍然报 `Operation not permitted errno=1`：

1. ✅ 鸿蒙纯净模式已关闭
2. ✅ APP流量管理权限已全部开启
3. ✅ 手机和电脑连接同一WiFi（非热点）
4. ✅ 电脑防火墙已关闭（Windows防火墙常见拦截）
5. ✅ 电脑浏览器能访问 `http://192.168.1.13:8080`
6. ✅ 已动态申请 `NEARBY_WIFI_DEVICES` 权限
7. ✅ `usesCleartextTraffic="true"` 已配置
8. ✅ `network_security_config.xml` 包含目标IP

## 文件清单

- `android/app/src/main/AndroidManifest.xml` - 权限声明
- `android/app/src/main/res/xml/network_security_config.xml` - 网络安全配置
- `pubspec.yaml` - 依赖管理
- `lib/core/utils/permission_helper.dart` - 权限工具类
- `lib/core/network/dio_config.dart` - 网络配置类

## 验证构建

```bash
cd client/mobile
flutter clean
flutter pub get
flutter run
```

真机调试（不要用模拟器，模拟器无法访问宿主机局域网IP）。