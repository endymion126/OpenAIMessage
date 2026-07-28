import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 消息风险等级
enum MessageRiskLevel {
  low,    // 日常寒暄、情感共鸣、闲聊
  medium, // 时间承诺、模糊邀约、非紧急决定
  high,   // 金钱交易、明确见面、合同签署、医疗建议
}

/// 待确认消息
class PendingConfirmation {
  final String id;
  final String conversationId;
  final String originalMessage;
  final String draftReply;
  final MessageRiskLevel riskLevel;
  final String riskReason;
  final DateTime createdAt;

  PendingConfirmation({
    required this.id,
    required this.conversationId,
    required this.originalMessage,
    required this.draftReply,
    required this.riskLevel,
    required this.riskReason,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversationId': conversationId,
    'originalMessage': originalMessage,
    'draftReply': draftReply,
    'riskLevel': riskLevel.name,
    'riskReason': riskReason,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PendingConfirmation.fromJson(Map<String, dynamic> json) {
    return PendingConfirmation(
      id: json['id'] as String,
      conversationId: json['conversationId'] as String,
      originalMessage: json['originalMessage'] as String,
      draftReply: json['draftReply'] as String,
      riskLevel: MessageRiskLevel.values.byName(json['riskLevel'] as String),
      riskReason: json['riskReason'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

/// 回复风险评估结果
class ReplyRiskAssessment {
  final bool containsCommitment;
  final List<String> riskyPhrases;

  ReplyRiskAssessment({
    required this.containsCommitment,
    required this.riskyPhrases,
  });
}

/// 待确认消息状态管理
class PendingConfirmationState {
  final List<PendingConfirmation> items;

  PendingConfirmationState({this.items = const []});

  PendingConfirmationState copyWith({List<PendingConfirmation>? items}) {
    return PendingConfirmationState(items: items ?? this.items);
  }

  int countForConversation(String conversationId) {
    return items.where((i) => i.conversationId == conversationId).length;
  }
}

/// 待确认消息 Notifier
class PendingConfirmationNotifier
    extends StateNotifier<PendingConfirmationState> {
  PendingConfirmationNotifier() : super(PendingConfirmationState());

  void add(PendingConfirmation item) {
    state = state.copyWith(items: [...state.items, item]);
  }

  void remove(String id) {
    state = state.copyWith(
      items: state.items.where((i) => i.id != id).toList(),
    );
  }

  void clear() {
    state = state.copyWith(items: []);
  }

  List<PendingConfirmation> getForConversation(String conversationId) {
    return state.items.where((i) => i.conversationId == conversationId).toList();
  }
}

/// Provider
final pendingConfirmationProvider =
    StateNotifierProvider<PendingConfirmationNotifier, PendingConfirmationState>(
  (ref) => PendingConfirmationNotifier(),
);
