import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/friend_request.dart';

/// 好友请求 Repository
class FriendRepository {
  final Dio _apiClient;
  
  FriendRepository(this._apiClient);
  
  /// 获取好友请求列表
  Future<List<FriendRequest>> getFriendRequests() async {
    try {
      final response = await _apiClient.get('/v1/friends/requests');
      final requests = response.data['requests'] as List<dynamic>;
      
      return requests
          .map((json) => FriendRequest.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('获取好友请求失败: $e');
      rethrow;
    }
  }
  
  /// 发送好友请求
  Future<String> sendFriendRequest(String friendId, {String? message}) async {
    try {
      final response = await _apiClient.post(
        '/v1/friends/requests',
        data: {
          'friend_id': friendId,
          'message': message,
        },
      );
      
      return response.data['request_id'] as String;
    } catch (e) {
      debugPrint('发送好友请求失败: $e');
      rethrow;
    }
  }
  
  /// 接受好友请求
  Future<void> acceptFriendRequest(String requestId) async {
    try {
      await _apiClient.post('/v1/friends/requests/$requestId/accept');
    } catch (e) {
      debugPrint('接受好友请求失败: $e');
      rethrow;
    }
  }
  
  /// 拒绝好友请求
  Future<void> rejectFriendRequest(String requestId) async {
    try {
      await _apiClient.post('/v1/friends/requests/$requestId/reject');
    } catch (e) {
      debugPrint('拒绝好友请求失败: $e');
      rethrow;
    }
  }
  
  /// 搜索用户
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      final response = await _apiClient.get('/v1/friends/search', queryParameters: {'q': query});
      return (response.data['users'] as List<dynamic>).cast<Map<String, dynamic>>().toList();
    } catch (e) {
      debugPrint('搜索用户失败: $e');
      rethrow;
    }
  }
  
  /// 获取好友列表
  Future<List<Map<String, dynamic>>> getFriends() async {
    try {
      final response = await _apiClient.get('/v1/friends');
      return (response.data['friends'] as List<dynamic>).cast<Map<String, dynamic>>().toList();
    } catch (e) {
      debugPrint('获取好友列表失败: $e');
      rethrow;
    }
  }
}