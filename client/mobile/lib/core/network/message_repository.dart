import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/message.dart';
import 'api_client.dart';

/// 消息 Repository
class MessageRepository {
  final Dio _apiClient;

  MessageRepository(this._apiClient);

  /// 获取消息列表
  Future<List<Message>> getMessages(
    String conversationId, {
    int? limit,
    int? beforeSeq,
  }) async {
    print('🌐 开始请求消息列表 API: conversationId=$conversationId');
    
    final response = await _apiClient.get(
      '/v1/conversations/$conversationId/messages',
      queryParameters: {
        if (limit != null) 'limit': limit,
        if (beforeSeq != null) 'before_seq': beforeSeq,
      },
    );
    
    print('🌐 消息API响应状态: ${response.statusCode}');
    print('🌐 消息API响应数据: ${response.data}');
    
    final data = response.data['data'] as List;
    print('🌐 消息列表数量: ${data.length}');
    
    final messages = <Message>[];
    for (int i = 0; i < data.length; i++) {
      final item = data[i];
      print('🌐 解析第${i + 1}条消息: $item');
      
      try {
        final msg = Message.fromJson(item);
        messages.add(msg);
        print('✅ 第${i + 1}条消息解析成功');
      } catch (e, stackTrace) {
        print('❌ 第${i + 1}条消息解析失败: $e');
        print('❌ 失败数据: $item');
        print('❌ 堆栈: $stackTrace');
        rethrow;
      }
    }
    
    return messages;
  }

  /// 发送消息（通过 HTTP，备用）
  Future<Message> sendMessage(
    String conversationId, {
    required String bodyType,
    String? content,
    String? url,
  }) async {
    final response = await _apiClient.post(
      '/v1/conversations/$conversationId/messages',
      data: {
        'body': {
          'type': bodyType,
          if (content != null) 'content': content,
          if (url != null) 'url': url,
        },
      },
    );
    return Message.fromJson(response.data);
  }
}

/// Provider
final messageRepositoryProvider = Provider<MessageRepository>((ref) {
  return MessageRepository(ref.watch(apiClientProvider));
});