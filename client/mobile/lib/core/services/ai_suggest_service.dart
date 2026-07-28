import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/message.dart';
import 'llm_service.dart';

/// AI 建议响应
class AISuggestResponse {
  final String suggestion;
  final List<AISuggestTopic> topics;

  AISuggestResponse({
    required this.suggestion,
    required this.topics,
  });

  factory AISuggestResponse.fromJson(Map<String, dynamic> json) {
    return AISuggestResponse(
      suggestion: json['suggestion'] as String? ?? '',
      topics: (json['topics'] as List<dynamic>?)
              ?.map((t) => AISuggestTopic.fromJson(t as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

/// AI 建议话题
class AISuggestTopic {
  final String title;
  final String description;

  AISuggestTopic({
    required this.title,
    required this.description,
  });

  factory AISuggestTopic.fromJson(Map<String, dynamic> json) {
    return AISuggestTopic(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
    );
  }
}

/// AI 建议服务
class AISuggestService {
  final LLMService _llmService;

  AISuggestService(this._llmService);

  /// 生成建议回复和话题
  Future<AISuggestResponse> getSuggestion({
    required String lastMessage,
    required List<Message> history,
  }) async {
    try {
      // 获取 AI 配置
      final configs = await _llmService.getAIConfigs();
      if (configs.isEmpty) {
        throw Exception('未配置 AI 服务');
      }

      final config = configs.first;

      // 构建对话历史
      final historyText = history.map((msg) {
        final sender = msg.senderType == 'human' ? '我' : '对方';
        return '$sender: ${msg.body.content ?? ''}';
      }).join('\n');

      // 构建 prompt
      final prompt = '''你是一个聊天助手，帮助用户回复消息。

对话历史：
$historyText

对方刚说：$lastMessage

请生成：
1. 一个自然、友好的建议回复（20-50字）
2. 3个可以继续聊的话题（基于对话内容）

用 JSON 格式返回：
{
  "suggestion": "建议回复内容",
  "topics": [
    {"title": "话题1", "description": "简短说明"},
    {"title": "话题2", "description": "简短说明"},
    {"title": "话题3", "description": "简短说明"}
  ]
}''';

      // 调用 LLM
      final messages = [
        LLMMessage(role: 'user', content: prompt),
      ];
      
      final result = await _llmService.chat(config, messages);
      final content = result.reply;
      
      // 解析 JSON 响应
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(content);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final json = jsonDecode(jsonStr) as Map<String, dynamic>;
        return AISuggestResponse.fromJson(json);
      }
      
      throw Exception('无法解析 LLM 响应');
    } catch (e) {
      rethrow;
    }
  }
}

/// Provider
final aiSuggestServiceProvider = Provider<AISuggestService>((ref) {
  return AISuggestService(ref.watch(llmServiceProvider));
});
