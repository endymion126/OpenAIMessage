import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/friend_request.dart';
import '../network/friend_repository.dart';
import '../providers/dio_provider.dart';

/// 好友请求状态管理
class FriendRequestNotifier extends StateNotifier<AsyncValue<List<FriendRequest>>> {
  final Ref _ref;
  final FriendRepository _repository;
  
  FriendRequestNotifier(this._ref, this._repository) : super(const AsyncValue.loading()) {
    _loadRequests();
  }
  
  /// 加载好友请求列表
  Future<void> _loadRequests() async {
    try {
      final requests = await _repository.getFriendRequests();
      state = AsyncValue.data(requests);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }
  
  /// 刷新好友请求列表
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    await _loadRequests();
  }
  
  /// 添加新的好友请求（从 WebSocket 接收）
  void addRequest(FriendRequest request) {
    final currentRequests = state.value ?? [];
    
    // 检查是否已存在
    if (currentRequests.any((r) => r.id == request.id)) {
      return;
    }
    
    // 添加到列表开头
    state = AsyncValue.data([request, ...currentRequests]);
  }
  
  /// 接受好友请求
  Future<void> acceptRequest(String requestId) async {
    try {
      await _repository.acceptFriendRequest(requestId);
      
      // 从列表中移除
      final currentRequests = state.value ?? [];
      state = AsyncValue.data(
        currentRequests.where((r) => r.id != requestId).toList(),
      );
    } catch (e) {
      rethrow;
    }
  }
  
  /// 拒绝好友请求
  Future<void> rejectRequest(String requestId) async {
    try {
      await _repository.rejectFriendRequest(requestId);
      
      // 从列表中移除
      final currentRequests = state.value ?? [];
      state = AsyncValue.data(
        currentRequests.where((r) => r.id != requestId).toList(),
      );
    } catch (e) {
      rethrow;
    }
  }
  
  /// 获取未处理请求数量
  int get unreadCount => state.value?.length ?? 0;
}

/// 好友请求 Repository Provider
final friendRepositoryProvider = Provider<FriendRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return FriendRepository(dio);
});

/// 好友请求状态 Provider
final friendRequestProvider = StateNotifierProvider<FriendRequestNotifier, AsyncValue<List<FriendRequest>>>((ref) {
  final repository = ref.watch(friendRepositoryProvider);
  return FriendRequestNotifier(ref, repository);
});

/// 未读好友请求数量 Provider
final unreadFriendRequestCountProvider = Provider<int>((ref) {
  final requests = ref.watch(friendRequestProvider);
  return requests.value?.length ?? 0;
});