import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import 'api_key_service.dart';

/// AI 配置模型（从后端获取）
class AIConfig {
  final String id;
  final String providerId;
  final String baseUrl;
  final String chatModel;
  final String? visionModel;
  final String? summaryModel;

  AIConfig({
    required this.id,
    required this.providerId,
    required this.baseUrl,
    required this.chatModel,
    this.visionModel,
    this.summaryModel,
  });

  factory AIConfig.fromJson(Map<String, dynamic> json) {
    return AIConfig(
      id: json['id'] as String,
      providerId: json['provider_id'] as String,
      baseUrl: json['base_url'] as String,
      chatModel: json['chat_model'] as String? ?? '',
      visionModel: json['vision_model'] as String?,
      summaryModel: json['summary_model'] as String?,
    );
  }
}

/// LLM 聊天消息（OpenAI 兼容格式）
class LLMMessage {
  final String role; // system, user, assistant
  final String content;

  LLMMessage({required this.role, required this.content});

  Map<String, dynamic> toJson() => {
        'role': role,
        'content': content,
      };
}

/// LLM 调用结果
class LLMResult {
  final String reply;
  final int? promptTokens;
  final int? completionTokens;

  LLMResult({
    required this.reply,
    this.promptTokens,
    this.completionTokens,
  });
}

/// LLM 服务 - 客户端直接调用 OpenAI 兼容接口
class LLMService {
  final Dio _apiClient;
  final ApiKeyService _apiKeyService;

  LLMService(this._apiClient, this._apiKeyService);

  /// 获取用户的所有 AI 配置
  Future<List<AIConfig>> getAIConfigs() async {
    final response = await _apiClient.get('/v1/users/me/ai-configs');
    final data = response.data['data'] as List;
    return data
        .map((e) => AIConfig.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// 调用 LLM 进行对话
  /// [config] AI 配置（base_url, chat_model）
  /// [messages] 对话上下文
  Future<LLMResult> chat(AIConfig config, List<LLMMessage> messages) async {
    final apiKey = await _apiKeyService.getApiKey(config.providerId);
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('未配置 API Key');
    }

    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 80),
      receiveTimeout: const Duration(seconds: 80),
    ));

    final response = await dio.post(
      '${config.baseUrl}/chat/completions',
      options: Options(headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      }),
      data: {
        'model': config.chatModel,
        'messages': messages.map((m) => m.toJson()).toList(),
      },
    );

    if (response.statusCode != 200) {
      throw Exception('LLM 调用失败: ${response.statusCode}');
    }

    final data = response.data;
    final choices = data['choices'] as List;
    if (choices.isEmpty) {
      throw Exception('LLM 返回空回复');
    }

    final reply = choices[0]['message']['content'] as String;
    final usage = data['usage'];

    return LLMResult(
      reply: reply,
      promptTokens: usage?['prompt_tokens'],
      completionTokens: usage?['completion_tokens'],
    );
  }
}

/// LLM Service Provider
final llmServiceProvider = Provider<LLMService>((ref) {
  return LLMService(
    ref.watch(apiClientProvider),
    ref.watch(apiKeyServiceProvider),
  );
});
