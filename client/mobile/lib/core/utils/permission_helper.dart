import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// 权限申请工具类
/// 解决鸿蒙4.2 / 安卓13+ 局域网访问 Operation not permitted errno=1
class PermissionHelper {
  /// 请求局域网访问权限
  /// 安卓13+ 必须动态申请 NEARBY_WIFI_DEVICES 权限
  static Future<bool> requestLanPermission() async {
    if (!Platform.isAndroid) {
      return true; // iOS/其他平台不需要
    }

    try {
      // 安卓13+ 局域网WIFI权限
      final status = await Permission.nearbyWifiDevices.request();
      
      if (status.isGranted) {
        debugPrint('✅ 局域网权限已授权');
        return true;
      } else if (status.isDenied) {
        debugPrint('⚠️ 局域网权限被拒绝，再次申请');
        final reRequest = await Permission.nearbyWifiDevices.request();
        return reRequest.isGranted;
      } else if (status.isPermanentlyDenied) {
        debugPrint('❌ 局域网权限永久拒绝，请在设置中手动开启');
        await openAppSettings();
        return false;
      }
      
      return status.isGranted;
    } catch (e) {
      debugPrint('❌ 权限申请异常: $e');
      return false;
    }
  }

  /// 检查并请求所有网络相关权限
  static Future<bool> requestAllNetworkPermissions() async {
    if (!Platform.isAndroid) {
      return true;
    }

    final results = await Future.wait([
      Permission.nearbyWifiDevices.request(),
      Permission.locationWhenInUse.request(), // 某些设备需要位置权限才能扫描WiFi
    ]);

    final allGranted = results.every((status) => status.isGranted);
    
    if (allGranted) {
      debugPrint('✅ 所有网络权限已授权');
    } else {
      debugPrint('⚠️ 部分权限未授权: $results');
    }
    
    return allGranted;
  }

  /// 检查当前权限状态
  static Future<Map<String, PermissionStatus>> checkPermissionStatus() async {
    if (!Platform.isAndroid) {
      return {};
    }

    return {
      'nearbyWifiDevices': await Permission.nearbyWifiDevices.status,
      'locationWhenInUse': await Permission.locationWhenInUse.status,
    };
  }
}