import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/relationship.dart';
import '../state/conversation_state.dart';
import '../state/message_state.dart';
import '../state/auth_state.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../network/api_client.dart';
import '../services/relationship_service.dart';

/// 关系状态
class RelationshipState {
  final List<Relationship> relationships;
  final int totalScore;
  final String trend;
  final Map<RelationshipStatus, int> distribution;
  final bool isLoading;
  final String? error;

  const RelationshipState({
    this.relationships = const [],
    this.totalScore = 0,
    this.trend = '',
    this.distribution = const {},
    this.isLoading = true,
    this.error,
  });

  RelationshipState copyWith({
    List<Relationship>? relationships,
    int? totalScore,
    String? trend,
    Map<RelationshipStatus, int>? distribution,
    bool? isLoading,
    String? error,
  }) {
    return RelationshipState(
      relationships: relationships ?? this.relationships,
      totalScore: totalScore ?? this.totalScore,
      trend: trend ?? this.trend,
      distribution: distribution ?? this.distribution,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  int get intimateCount => distribution[RelationshipStatus.intimate] ?? 0;
  int get fadingCount => distribution[RelationshipStatus.fading] ?? 0;
  int get attentionCount => distribution[RelationshipStatus.attention] ?? 0;
  int get warningCount => distribution[RelationshipStatus.warning] ?? 0;

  /// 获取需要关注的关系（预警+待关注+变淡）
  /// 按状态优先级排序：预警 > 待关注 > 变淡
  List<Relationship> get needsAttention {
    final warning = relationships.where((r) => r.status == RelationshipStatus.warning).toList();
    final attention = relationships.where((r) => r.status == RelationshipStatus.attention).toList();
    final fading = relationships.where((r) => r.status == RelationshipStatus.fading).toList();
    return [...warning, ...attention, ...fading];
  }
}

/// 关系状态管理
class RelationshipNotifier extends StateNotifier<RelationshipState> {
  final Ref ref;

  RelationshipNotifier(this.ref) : super(const RelationshipState());

  /// 加载关系数据
  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      print('🔍 [Relationship] 开始加载关系数据');
      
      // 1. 获取会话列表
      final convState = ref.read(conversationListProvider);
      final conversations = convState.conversations;
      
      print('🔍 [Relationship] 会话总数: ${conversations.length}');

      if (conversations.isEmpty) {
        print('⚠️ [Relationship] 会话列表为空');
        state = state.copyWith(
          relationships: [],
          totalScore: 0,
          trend: '',
          distribution: {},
          isLoading: false,
        );
        return;
      }

      // 2. 过滤私聊会话
      final directConvs = conversations.where((c) {
        print('  - 会话 ${c.id}: type=${c.type}, name=${c.name}');
        return c.type == 'direct';
      }).toList();
      
      print('🔍 [Relationship] 私聊会话数: ${directConvs.length}');

      // 3. 获取当前用户ID
      final authState = ref.read(authStateProvider);
      final currentUserId =
          authState is AuthAuthenticated ? authState.user.id : null;

      if (currentUserId == null) {
        throw Exception('用户未登录');
      }

      // 4. 计算每个关系的健康分
      final relationships = <Relationship>[];

      for (final conv in directConvs) {
        // 获取消息列表
        var messagesState = ref.read(messagesProvider(conv.id));
        var messages = messagesState.valueOrNull ?? [];
        
        print('🔍 [Relationship] 会话 ${conv.name} 消息数: ${messages.length}');
        
        // 如果消息还在加载中，等待一下
        if (messagesState.isLoading) {
          print('🔍 [Relationship] 等待消息加载: ${conv.id}');
          await Future.delayed(const Duration(milliseconds: 500));
          messagesState = ref.read(messagesProvider(conv.id));
          messages = messagesState.valueOrNull ?? [];
          print('🔍 [Relationship] 等待后消息数: ${messages.length}');
        }

        if (messages.isEmpty) {
          print('⚠️ [Relationship] 跳过空消息会话: ${conv.name}');
          continue;
        }

        // 计算关系健康分
        print('🔍 [Relationship] 开始计算: ${conv.name}');
        final relationship = await RelationshipService.calculateRelationship(
          conversation: conv,
          messages: messages,
          currentUserId: currentUserId,
          apiClient: ref.read(apiClientProvider),
        );
        
        print('🔍 [Relationship] 计算结果: ${conv.name} -> ${relationship != null ? "成功" : "失败"}');

        if (relationship != null) {
          print('✅ [Relationship] 添加关系: ${relationship.name}, 分数=${relationship.score}');
          relationships.add(relationship);
        }
      }

      // 5. 排序（预警优先）
      relationships.sort((a, b) {
        // 先按状态排序
        final statusOrder = {
          RelationshipStatus.warning: 0,
          RelationshipStatus.attention: 1,
          RelationshipStatus.fading: 2,
          RelationshipStatus.intimate: 3,
        };
        final statusCompare =
            statusOrder[a.status]!.compareTo(statusOrder[b.status]!);
        if (statusCompare != 0) return statusCompare;

        // 再按分数排序
        return a.score.compareTo(b.score);
      });

      // 6. 计算总分和分布
      final totalScore = _calculateTotalScore(relationships);
      final distribution = _calculateDistribution(relationships);
      
      print('✅ [Relationship] 计算完成: 关系数=${relationships.length}, 总分=$totalScore');
      print('✅ [Relationship] 分布: 亲密=${distribution[RelationshipStatus.intimate] ?? 0}, 变淡=${distribution[RelationshipStatus.fading] ?? 0}, 待关注=${distribution[RelationshipStatus.attention] ?? 0}, 预警=${distribution[RelationshipStatus.warning] ?? 0}');

      // 7. 获取趋势（从本地存储）
      final trend = await _getTrend(totalScore);

      // 8. 保存当前分数到历史记录
      await _saveScoreHistory(totalScore);

      state = RelationshipState(
        relationships: relationships,
        totalScore: totalScore,
        trend: trend,
        distribution: distribution,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// 计算总分（加权平均）
  int _calculateTotalScore(List<Relationship> relationships) {
    if (relationships.isEmpty) return 0;

    // 预警关系权重更高（需要关注）
    double totalWeight = 0;
    double weightedSum = 0;

    for (final rel in relationships) {
      final weight = rel.status == RelationshipStatus.warning ? 2.0 : 1.0;
      totalWeight += weight;
      weightedSum += rel.score * weight;
    }

    return (weightedSum / totalWeight).round().clamp(0, 100);
  }

  /// 计算状态分布
  Map<RelationshipStatus, int> _calculateDistribution(
      List<Relationship> relationships) {
    final distribution = <RelationshipStatus, int>{};

    for (final rel in relationships) {
      distribution[rel.status] = (distribution[rel.status] ?? 0) + 1;
    }

    return distribution;
  }

  /// 获取趋势（与上月对比）
  Future<String> _getTrend(int currentScore) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('relationship_score_history');

      if (historyJson == null) {
        return '首次评估';
      }

      final history = Map<String, int>.from(jsonDecode(historyJson));
      final now = DateTime.now();
      final lastMonth = DateTime(now.year, now.month - 1);

      final lastMonthKey = '${lastMonth.year}-${lastMonth.month}';
      final lastMonthScore = history[lastMonthKey];

      if (lastMonthScore == null) {
        return '首次评估';
      }

      final diff = currentScore - lastMonthScore;
      if (diff > 0) {
        return '▲ 较上月 +$diff';
      } else if (diff < 0) {
        return '▼ 较上月 $diff';
      } else {
        return '较上月持平';
      }
    } catch (e) {
      return '';
    }
  }

  /// 保存分数到历史记录
  Future<void> _saveScoreHistory(int score) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('relationship_score_history');
      final history = historyJson != null
          ? Map<String, int>.from(jsonDecode(historyJson))
          : <String, int>{};

      final now = DateTime.now();
      final key = '${now.year}-${now.month}';
      history[key] = score;

      // 只保留最近12个月的数据
      final sortedKeys = history.keys.toList()..sort();
      if (sortedKeys.length > 12) {
        for (final oldKey in sortedKeys.take(sortedKeys.length - 12)) {
          history.remove(oldKey);
        }
      }

      await prefs.setString('relationship_score_history', jsonEncode(history));
    } catch (e) {
      // 忽略保存错误
    }
  }

  /// 刷新关系数据
  Future<void> refresh() async {
    await load();
  }
}

/// Provider
final relationshipProvider =
    StateNotifierProvider<RelationshipNotifier, RelationshipState>((ref) {
  return RelationshipNotifier(ref);
});