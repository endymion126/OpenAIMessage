import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// API Key 安全存储服务
/// MVP 阶段使用 SharedPreferences，后续可升级到 flutter_secure_storage
/// Key 按 provider_id 存储：ai_api_key_{provider_id}
class ApiKeyService {
  static const String _keyPrefix = 'ai_api_key_';

  /// 保存指定供应商的 API Key
  Future<void> saveApiKey(String providerId, String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_keyPrefix$providerId', apiKey);
  }

  /// 获取指定供应商的 API Key
  Future<String?> getApiKey(String providerId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_keyPrefix$providerId');
  }

  /// 删除指定供应商的 API Key
  Future<void> deleteApiKey(String providerId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_keyPrefix$providerId');
  }

  /// 清除所有 API Key（登出时调用）
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_keyPrefix));
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}

/// API Key Service Provider
final apiKeyServiceProvider = Provider<ApiKeyService>((ref) {
  return ApiKeyService();
});
