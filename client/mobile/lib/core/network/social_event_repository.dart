import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/social_event.dart';
import 'api_client.dart';

/// 社交事件网络仓库
class SocialEventRepository {
  final Dio _apiClient;

  SocialEventRepository(this._apiClient);

  /// 获取事件列表
  Future<List<SocialEvent>> getEvents({
    DateTime? from,
    DateTime? to,
  }) async {
    final now = DateTime.now();
    final fromStr = (from ?? now).toIso8601String().split('T').first;
    final toStr = (to ?? now.add(const Duration(days: 365)))
        .toIso8601String().split('T').first;

    final response = await _apiClient.get(
      '/v1/social-events',
      queryParameters: {'from': fromStr, 'to': toStr},
    );

    final data = response.data['data'] as List;
    return data.map((e) => SocialEvent.fromJson(e)).toList();
  }

  /// 创建事件
  Future<SocialEvent> createEvent(SocialEvent event) async {
    final response = await _apiClient.post(
      '/v1/social-events',
      data: event.toJson(),
    );
    return SocialEvent.fromJson(response.data['data']);
  }

  /// 更新事件
  Future<void> updateEvent(SocialEvent event) async {
    await _apiClient.put('/v1/social-events/${event.id}', data: event.toJson());
  }

  /// 删除事件
  Future<void> deleteEvent(String eventId) async {
    await _apiClient.delete('/v1/social-events/$eventId');
  }
}

/// Provider
final socialEventRepositoryProvider = Provider<SocialEventRepository>((ref) {
  return SocialEventRepository(ref.watch(apiClientProvider));
});