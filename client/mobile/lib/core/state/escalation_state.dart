import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 接管请求类型
enum EscalationType {
  guardrail,  // 护栏触发（敏感话题）
  conflict,   // 情绪冲突
}

/// 建议回复
class SuggestedReply {
  final String label;
  final String text;
  final String? note;

  SuggestedReply({
    required this.label,
    required this.text,
    this.note,
  });
}

/// 情绪分析
class EmotionAnalysis {
  final bool hasConflict;
  final List<String> emotionTags;
  final String analysis;

  EmotionAnalysis({
    required this.hasConflict,
    required this.emotionTags,
    required this.analysis,
  });
}

/// 接管请求状态
class EscalationState {
  final String conversationId;
  final EscalationType type;
  final String reason;
  final String? lastPeerMessage;  // 对方最后一条消息
  final List<SuggestedReply> suggestions;
  final EmotionAnalysis? emotionAnalysis;
  final DateTime createdAt;

  EscalationState({
    required this.conversationId,
    required this.type,
    required this.reason,
    this.lastPeerMessage,
    this.suggestions = const [],
    this.emotionAnalysis,
    required this.createdAt,
  });
}

/// 接管请求状态管理
class EscalationNotifier extends StateNotifier<EscalationState?> {
  EscalationNotifier() : super(null);

  /// 触发接管请求
  void trigger(EscalationState state) {
    state = state;
  }

  /// 清除接管请求
  void clear() {
    state = null;
  }

  /// 获取指定会话的接管请求
  EscalationState? getForConversation(String conversationId) {
    if (state?.conversationId == conversationId) {
      return state;
    }
    return null;
  }
}

/// Provider
final escalationProvider =
    StateNotifierProvider<EscalationNotifier, EscalationState?>((ref) {
  return EscalationNotifier();
});
