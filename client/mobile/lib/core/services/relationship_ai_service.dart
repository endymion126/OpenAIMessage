import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/relationship.dart';
import 'llm_service.dart';

/// 缓存的建议数据
class _CachedSuggestion {
  final String title;
  final String content;
  final DateTime cachedAt;

  _CachedSuggestion({
    required this.title,
    required this.content,
    required this.cachedAt,
  });

  bool isExpired({int maxAgeHours = 24}) {
    return DateTime.now().difference(cachedAt).inHours >= maxAgeHours;
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'content': content,
    'cachedAt': cachedAt.toIso8601String(),
  };

  factory _CachedSuggestion.fromJson(Map<String, dynamic> json) {
    return _CachedSuggestion(
      title: json['title'] as String,
      content: json['content'] as String,
      cachedAt: DateTime.parse(json['cachedAt'] as String),
    );
  }
}

/// 关系AI建议服务
/// 
/// 使用LLM生成个性化维护建议，带缓存
class RelationshipAIService {
  final LLMService _llmService;
  
  /// 内存缓存
  final Map<String, _CachedSuggestion> _memoryCache = {};
  
  /// 缓存有效期（小时）
  static const int _cacheMaxAgeHours = 24;

  RelationshipAIService(this._llmService);

  /// 生成建议（带缓存）
  Future<_CachedSuggestion> _generateSuggestion(Relationship relationship) async {
    final cacheKey = 'relationship_${relationship.conversationId}__suggestion';
    
    // 1. 检查内存缓存
    if (_memoryCache.containsKey(cacheKey)) {
      final cached = _memoryCache[cacheKey]!;
      if (!cached.isExpired(maxAgeHours: _cacheMaxAgeHours)) {
        debugPrint('✅ [RelationshipAI] 使用内存缓存: ${relationship.name}');
        return cached;
      }
    }
    
    // 2. 检查磁盘缓存
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheJson = prefs.getString(cacheKey);
      if (cacheJson != null) {
        final cached = _CachedSuggestion.fromJson(
          json.decode(cacheJson) as Map<String, dynamic>,
        );
        if (!cached.isExpired(maxAgeHours: _cacheMaxAgeHours)) {
          debugPrint('✅ [RelationshipAI] 使用磁盘缓存: ${relationship.name}');
          _memoryCache[cacheKey] = cached;
          return cached;
        }
      }
    } catch (e) {
      debugPrint('⚠️ [RelationshipAI] 读取缓存失败: $e');
    }
    
    // 3. 生成新建议
    debugPrint('🔄 [RelationshipAI] 生成新建议: ${relationship.name}');
    final title = await generateSuggestionTitle(relationship);
    final content = await generateSuggestionContent(relationship);
    
    final suggestion = _CachedSuggestion(
      title: title,
      content: content,
      cachedAt: DateTime.now(),
    );
    
    // 4. 保存缓存
    _memoryCache[cacheKey] = suggestion;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(cacheKey, json.encode(suggestion.toJson()));
    } catch (e) {
      debugPrint('⚠️ [RelationshipAI] 保存缓存失败: $e');
    }
    
    return suggestion;
  }

  /// 获取建议标题（带缓存）
  Future<String> getCachedSuggestionTitle(Relationship relationship) async {
    final suggestion = await _generateSuggestion(relationship);
    return suggestion.title;
  }

  /// 获取建议内容（带缓存）
  Future<String> getCachedSuggestionContent(Relationship relationship) async {
    final suggestion = await _generateSuggestion(relationship);
    return suggestion.content;
  }

  /// 清除指定关系的缓存
  Future<void> clearCache(String conversationId) async {
    final cacheKey = 'relationship_${conversationId}__suggestion';
    _memoryCache.remove(cacheKey);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(cacheKey);
    } catch (e) {
      debugPrint('⚠️ [RelationshipAI] 清除缓存失败: $e');
    }
  }

  /// 清除所有缓存
  Future<void> clearAllCache() async {
    _memoryCache.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith('relationship_') && k.endsWith('_suggestion'));
      for (final key in keys) {
        await prefs.remove(key);
      }
    } catch (e) {
      debugPrint('⚠️ [RelationshipAI] 清除所有缓存失败: $e');
    }
  }

  /// 生成分身建议标题
  Future<String> generateSuggestionTitle(Relationship relationship) async {
    try {
      final configs = await _llmService.getAIConfigs();
      if (configs.isEmpty) {
        return _getFallbackTitle(relationship);
      }

      final config = configs.first;
      final messages = [
        LLMMessage(role: 'system', content: _buildTitlePrompt(relationship)),
        LLMMessage(role: 'user', content: '请生成一个简短的建议标题（15字以内）'),
      ];

      final result = await _llmService.chat(config, messages);
      return result.reply.trim();
    } catch (e) {
      debugPrint('⚠️ [RelationshipAI] 生成标题失败: $e');
      return _getFallbackTitle(relationship);
    }
  }

  /// 生成分身建议内容
  Future<String> generateSuggestionContent(Relationship relationship) async {
    try {
      final configs = await _llmService.getAIConfigs();
      if (configs.isEmpty) {
        return _getFallbackContent(relationship);
      }

      final config = configs.first;
      final messages = [
        LLMMessage(role: 'system', content: _buildContentPrompt(relationship)),
        LLMMessage(role: 'user', content: '请生成维护建议（100字以内）'),
      ];

      final result = await _llmService.chat(config, messages);
      return result.reply.trim();
    } catch (e) {
      debugPrint('⚠️ [RelationshipAI] 生成内容失败: $e');
      return _getFallbackContent(relationship);
    }
  }

  /// 生成回复草稿
  Future<String?> generateReplyDraft({
    required Relationship relationship,
    required String context,
  }) async {
    try {
      final configs = await _llmService.getAIConfigs();
      if (configs.isEmpty) {
        return null;
      }

      final config = configs.first;
      final messages = [
        LLMMessage(
          role: 'system',
          content: '''
你是一个社交助手，帮助用户维护人际关系。
关系对象：${relationship.name}
关系状态：${relationship.status.label}
上次互动：${relationship.daysSinceInteraction}天前
互动历史：
$context

请生成一条温暖、真诚的问候消息（50字左右）。
要求：
1. 自然不生硬
2. 提及共同话题或近况
3. 引导对方回复
''',
        ),
        LLMMessage(role: 'user', content: '请生成回复草稿'),
      ];

      final result = await _llmService.chat(config, messages);
      return result.reply.trim();
    } catch (e) {
      debugPrint('⚠️ [RelationshipAI] 生成草稿失败: $e');
      return null;
    }
  }

  /// 构建标题提示词
  String _buildTitlePrompt(Relationship rel) {
    return '''
你是一个社交助手，帮助用户维护人际关系。
关系对象：${rel.name}
关系分数：${rel.score}
关系状态：${rel.status.label}
上次互动：${rel.daysSinceInteraction}天前
原因：${rel.reason}

请根据以上信息，生成一个简短的维护建议标题（15字以内）。

示例格式：
- 给{名字}补一份「迟到的认真」
- 主动问候{名字}的近况
- 重新激活与{名字}的互动
- 约TA出来聚聚

直接输出标题，不要解释。
''';
  }

  /// 构建内容提示词
  String _buildContentPrompt(Relationship rel) {
    String urgency = '';
    if (rel.status == RelationshipStatus.warning) {
      urgency = '⚠️ 关系需要紧急维护';
    } else if (rel.status == RelationshipStatus.attention) {
      urgency = '💡 关系需要主动维护';
    } else if (rel.status == RelationshipStatus.fading) {
      urgency = '📉 关系需要激活';
    }

    return '''
你是一个社交助手，帮助用户维护人际关系。

$urgency

关系对象：${rel.name}
关系状态：${rel.status.label}
健康分数：${rel.score}
上次互动：${rel.daysSinceInteraction}天前
原因分析：${rel.reason}

请生成一段维护建议（100字以内），包含：
1. 为什么需要维护（结合数据）
2. 具体行动建议
3. 预期效果

保持温暖、真诚的语气，不要说教。
直接输出建议，不要解释。
''';
  }

  /// 兜底标题
  String _getFallbackTitle(Relationship rel) {
    switch (rel.status) {
      case RelationshipStatus.warning:
        return '给${rel.name}补一份「迟到的认真」';
      case RelationshipStatus.attention:
        return '主动问候${rel.name}的近况';
      case RelationshipStatus.fading:
        return '重新激活与${rel.name}的互动';
      default:
        return '继续维护与${rel.name}的关系';
    }
  }

  /// 兜底内容
  String _getFallbackContent(Relationship rel) {
    switch (rel.status) {
      case RelationshipStatus.warning:
        return '分身已起草一段结合你们过往情谊的问候，比普通的问候更打动人。或约TA下周聚聚——很久没见了。';
      case RelationshipStatus.attention:
        return '分身建议主动问候TA最近的近况，保持关系温度。';
      case RelationshipStatus.fading:
        return '分身建议分享一些有趣的内容，重新激活互动。';
      default:
        return '继续保持，你们的关系很健康！';
    }
  }
}