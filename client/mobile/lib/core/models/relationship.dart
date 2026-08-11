import 'package:flutter/material.dart';

/// 关系状态枚举
enum RelationshipStatus {
  intimate('亲密', '🟢', Color(0xFF7BC79F)),
  fading('变淡', '🟡', Color(0xFFE8C87E)),
  attention('待关注', '🟠', Color(0xFFE09A5B)),
  warning('预警', '🔴', Color(0xFFD97B6C));

  final String label;
  final String emoji;
  final Color color;
  const RelationshipStatus(this.label, this.emoji, this.color);
  
  /// 根据分数判断状态
  static RelationshipStatus fromScore(int score, int daysSinceLastMsg) {
    if (daysSinceLastMsg >= 21 || score < 40) {
      return RelationshipStatus.warning;
    } else if (daysSinceLastMsg >= 14 || score < 60) {
      return RelationshipStatus.attention;
    } else if (daysSinceLastMsg >= 7 || score < 75) {
      return RelationshipStatus.fading;
    } else {
      return RelationshipStatus.intimate;
    }
  }
}

/// 关系模型
class Relationship {
  final String userId;              // 对方用户ID
  final String conversationId;      // 会话ID
  final String name;                // 对方昵称
  final String? avatar;             // 对方头像URL
  final String? avatarColor;        // 头像背景色（本地生成）
  final int score;                  // 健康分 0-100
  final RelationshipStatus status;
  final String reason;              // 原因说明
  final String suggestion;          // 操作建议
  final DateTime lastInteraction;   // 最后互动时间
  final int daysSinceInteraction;   // 距离上次互动天数
  
  // 互动统计
  final int messagesLast7Days;
  final int messagesLast30Days;
  final double replyRatio;          // 回复率 0-1
  
  const Relationship({
    required this.userId,
    required this.conversationId,
    required this.name,
    this.avatar,
    this.avatarColor,
    required this.score,
    required this.status,
    required this.reason,
    required this.suggestion,
    required this.lastInteraction,
    required this.daysSinceInteraction,
    this.messagesLast7Days = 0,
    this.messagesLast30Days = 0,
    this.replyRatio = 0.0,
  });
  
  /// 头像显示文字（名字首字）
  String get avatarText => name.isNotEmpty ? name[0] : '?';
}

/// 关系健康总分
class RelationshipHealthSummary {
  final int totalScore;
  final String trend;
  final Map<RelationshipStatus, int> distribution;
  final DateTime calculatedAt;
  
  const RelationshipHealthSummary({
    required this.totalScore,
    required this.trend,
    required this.distribution,
    required this.calculatedAt,
  });
  
  int get intimateCount => distribution[RelationshipStatus.intimate] ?? 0;
  int get fadingCount => distribution[RelationshipStatus.fading] ?? 0;
  int get attentionCount => distribution[RelationshipStatus.attention] ?? 0;
  int get warningCount => distribution[RelationshipStatus.warning] ?? 0;
}