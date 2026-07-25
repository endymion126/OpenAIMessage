import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_client.dart';

/// 群聊仓库
class GroupRepository {
  final Dio _apiClient;

  GroupRepository(this._apiClient);

  /// 创建群聊
  Future<Map<String, dynamic>> createGroup({
    String? name,
    String? avatar,
    required List<String> memberIds,
  }) async {
    final response = await _apiClient.post('/v1/conversations/group', data: {
      'name': name,
      'avatar': avatar,
      'member_ids': memberIds,
    });

    return response.data;
  }

  /// 获取群成员列表
  Future<Map<String, dynamic>> getGroupMembers(String conversationId) async {
    final response = await _apiClient.get('/v1/conversations/$conversationId/members');
    return response.data;
  }

  /// 添加群成员
  Future<void> addGroupMembers(String conversationId, List<String> userIds) async {
    await _apiClient.post('/v1/conversations/$conversationId/members', data: {
      'user_ids': userIds,
    });
  }

  /// 移除群成员
  Future<void> removeChatMember(String conversationId, String userId) async {
    await _apiClient.delete('/v1/conversations/$conversationId/members/$userId');
  }

  /// 退出群聊
  Future<void> quitGroup(String conversationId) async {
    await _apiClient.post('/v1/conversations/$conversationId/quit');
  }

  /// 解散群聊
  Future<void> dissolveGroup(String conversationId) async {
    await _apiClient.delete('/v1/conversations/$conversationId');
  }

  /// 更新群聊信息
  Future<void> updateGroup({
    required String conversationId,
    String? name,
    String? avatar,
  }) async {
    await _apiClient.patch('/v1/conversations/$conversationId', data: {
      if (name != null) 'name': name,
      if (avatar != null) 'avatar': avatar,
    });
  }
}

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(ref.read(apiClientProvider));
});