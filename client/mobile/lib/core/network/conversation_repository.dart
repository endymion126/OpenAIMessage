import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/conversation.dart';
import 'api_client.dart';

/// 会话 Repository
class ConversationRepository {
  final Dio _apiClient;

  ConversationRepository(this._apiClient);

  /// 获取会话列表
  Future<List<Conversation>> getConversations({
    int? limit,
    int? offset,
  }) async {
    print('🌐 开始请求会话列表 API...');
    
    final response = await _apiClient.get(
      '/v1/conversations',
      queryParameters: {
        if (limit != null) 'limit': limit,
        if (offset != null) 'offset': offset,
      },
    );
    
    print('🌐 API响应状态: ${response.statusCode}');
    print('🌐 API响应数据: ${response.data}');
    
    // 检查data字段是否存在且为List
    if (response.data == null || response.data['data'] == null) {
      print('⚠️ API响应data为null，返回空列表');
      return [];
    }
    
    final data = response.data['data'];
    if (data is! List) {
      print('❌ API响应data不是List类型: ${data.runtimeType}');
      return [];
    }
    
    print('🌐 会话列表数量: ${data.length}');
    
    final conversations = <Conversation>[];
    for (int i = 0; i < data.length; i++) {
      final item = data[i] as Map<String, dynamic>;
      print('🌐 解析第${i + 1}个会话: $item');
      
      try {
        final conv = Conversation.fromJson(item);
        conversations.add(conv);
        print('✅ 第${i + 1}个会话解析成功');
      } catch (e, stackTrace) {
        print('❌ 第${i + 1}个会话解析失败: $e');
        print('❌ 失败数据: $item');
        print('❌ 堆栈: $stackTrace');
        rethrow;
      }
    }
    
    return conversations;
  }

  /// 获取单个会话
  Future<Conversation> getConversation(String id) async {
    final response = await _apiClient.get('/v1/conversations/$id');
    return Conversation.fromJson(response.data);
  }

  /// 创建会话
  Future<Conversation> createConversation({
    required String type,
    String? name,
    List<String>? participantIds,
  }) async {
    final response = await _apiClient.post(
      '/v1/conversations',
      data: {
        'type': type,
        if (name != null) 'name': name,
        if (participantIds != null) 'participant_ids': participantIds,
      },
    );
    return Conversation.fromJson(response.data);
  }

  /// 更新会话
  Future<void> updateConversation(String id, Map<String, dynamic> updates) async {
    await _apiClient.patch(
      '/v1/conversations/$id',
      data: updates,
    );
  }

  /// 删除会话
  Future<void> deleteConversation(String id) async {
    await _apiClient.delete('/v1/conversations/$id');
  }

  /// 更新托管设置
  /// [mode] human / hosted / paused
  /// [hostAgentId] 托管 Agent ID（mode=hosted 时必传）
  Future<void> updateHosting(String id, {
    required String mode,
    String? hostAgentId,
  }) async {
    await _apiClient.post(
      '/v1/conversations/$id/hosting',
      data: {
        'mode': mode,
        if (hostAgentId != null) 'host_agent_id': hostAgentId,
      },
    );
  }
}

/// Provider
final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  return ConversationRepository(ref.watch(apiClientProvider));
});