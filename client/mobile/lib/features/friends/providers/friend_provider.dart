import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/websocket_dispatcher.dart';
import '../models/friendship.dart';

part 'friend_provider.freezed.dart';

/// 好友列表状态
@freezed
class FriendListState with _$FriendListState {
  const factory FriendListState({
    @Default([]) List<Friendship> friends,
    @Default([]) List<FriendRequest> requests,
    @Default(false) bool isLoading,
    String? error,
  }) = _FriendListState;
}

/// 好友状态管理
class FriendNotifier extends StateNotifier<FriendListState> {
  final Dio _apiClient;
  final Ref _ref;
  StreamSubscription? _wsSubscription;
  
  FriendNotifier(this._apiClient, this._ref) : super(const FriendListState()) {
    _listenToWebSocket();
  }
  
  /// 监听 WebSocket 好友请求
  void _listenToWebSocket() {
    debugPrint('👂 FriendNotifier 开始监听 WebSocket');
    _wsSubscription = WebSocketDispatcher.instance.stream.listen((event) {
      debugPrint('📨 FriendNotifier 收到 WebSocket 消息: type=${event.type}');
      if (event.type == WsMessageType.friendRequest) {
        debugPrint('🎉 收到好友请求: ${event.data}');
        _handleFriendRequest(event.data);
      } else if (event.type == WsMessageType.friendAutoAccepted) {
        debugPrint('🎉 收到好友自动接受通知: ${event.data}');
        _handleFriendAutoAccepted(event.data);
      }
    });
  }
  
  /// 处理好友自动接受（双向请求）
  void _handleFriendAutoAccepted(Map<String, dynamic> data) {
    debugPrint('🎉 处理好友自动接受: $data');
    
    // 重新加载好友申请列表（确保数据一致）
    debugPrint('🎉 准备调用 loadRequests()');
    loadRequests().then((_) {
      debugPrint('🎉 loadRequests() 完成');
    });
    
    // 刷新好友列表
    debugPrint('🎉 准备调用 loadFriends()');
    loadFriends().then((_) {
      debugPrint('🎉 loadFriends() 完成');
    });
  }
  
  /// 处理好友请求
  void _handleFriendRequest(Map<String, dynamic> data) {
    debugPrint('🎉 收到好友请求: $data');
    
    try {
      final request = FriendRequest.fromJson({
        'id': data['request_id'],
        'user_id': data['sender_id'],
        'nickname': data['sender_name'] ?? '用户',
        'message': data['message'],
        'created_at': data['created_at'],
      });
      
      debugPrint('✅ FriendRequest 解析成功: id=${request.id}, nickname=${request.nickname}');
      
      // 添加到请求列表（去重）
      final currentRequests = state.requests;
      if (!currentRequests.any((r) => r.id == request.id)) {
        state = state.copyWith(requests: [request, ...currentRequests]);
        debugPrint('✅ 好友请求已添加到列表，当前共 ${state.requests.length} 个请求');
      } else {
        debugPrint('⚠️ 好友请求已存在，跳过添加');
      }
    } catch (e) {
      debugPrint('❌ 处理好友请求失败: $e');
    }
  }

  /// 加载好友列表
  Future<void> loadFriends() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiClient.get('/v1/friends');
      final friends = (response.data['friends'] as List)
          .map((json) => Friendship.fromJson(json))
          .toList();
      state = state.copyWith(friends: friends, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// 加载好友申请列表
  Future<void> loadRequests() async {
    debugPrint('📥 开始加载好友申请列表');
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiClient.get('/v1/friends/requests');
      debugPrint('📥 好友申请列表响应: ${response.data}');
      final requests = (response.data['requests'] as List?)
          ?.map((json) => FriendRequest.fromJson(json))
          .toList() ?? [];
      debugPrint('📥 解析后的好友申请列表: ${requests.length} 条');
      state = state.copyWith(requests: requests, isLoading: false);
    } catch (e) {
      debugPrint('❌ 加载好友申请列表失败: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// 搜索用户
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final response = await _apiClient.get(
      '/v1/friends/search',
      queryParameters: {'q': query},
    );
    final users = response.data['users'] as List?;
    return users?.map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
  }

  /// 发送好友申请
  Future<bool> sendRequest(String friendId, {String? message}) async {
    try {
      await _apiClient.post('/v1/friends/request', data: {
        'friend_id': friendId,
        if (message != null) 'message': message,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  /// 接受好友申请
  Future<bool> acceptRequest(String requestId) async {
    try {
      await _apiClient.post('/v1/friends/requests/$requestId/accept');
      // 从申请列表移除
      final requests = state.requests.where((r) => r.id != requestId).toList();
      state = state.copyWith(requests: requests);
      // 重新加载好友列表
      await loadFriends();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// 拒绝好友申请
  Future<bool> rejectRequest(String requestId) async {
    try {
      await _apiClient.post('/v1/friends/requests/$requestId/reject');
      // 从申请列表移除
      final requests = state.requests.where((r) => r.id != requestId).toList();
      state = state.copyWith(requests: requests);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// 设置好友备注
  Future<bool> setAlias(String friendId, String alias) async {
    try {
      await _apiClient.patch('/v1/friends/$friendId', data: {'alias': alias});
      // 更新本地状态
      final friends = state.friends.map((f) {
        if (f.friendId == friendId) {
          return Friendship(
            id: f.id,
            friendId: f.friendId,
            nickname: f.nickname,
            avatar: f.avatar,
            alias: alias,
            createdAt: f.createdAt,
          );
        }
        return f;
      }).toList();
      state = state.copyWith(friends: friends);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// 删除好友
  Future<bool> deleteFriend(String friendId) async {
    try {
      await _apiClient.delete('/v1/friends/$friendId');
      // 从列表移除
      final friends = state.friends.where((f) => f.friendId != friendId).toList();
      state = state.copyWith(friends: friends);
      return true;
    } catch (e) {
      return false;
    }
  }
}

/// Provider
final friendProvider = StateNotifierProvider<FriendNotifier, FriendListState>((ref) {
  return FriendNotifier(ref.watch(apiClientProvider), ref);
});