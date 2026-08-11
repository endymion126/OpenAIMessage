import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/relationship.dart';
import '../models/conversation.dart';
import '../models/message.dart';

/// 关系健康服务
/// 
/// 计算关系的健康分数、状态、原因和建议
class RelationshipService {
  /// 计算单个关系的健康数据
  static Future<Relationship?> calculateRelationship({
    required Conversation conversation,
    required List<Message> messages,
    required String currentUserId,
    required Dio apiClient,
  }) async {
    if (messages.isEmpty) return null;

    try {
      // 1. 获取对方信息
      final peerInfo = await _getPeerInfo(conversation, apiClient);
      if (peerInfo == null) return null;

      // 2. 计算统计数据
      final now = DateTime.now();
      final lastMsg = messages.first; // 消息按seq降序，第一条是最新
      final daysSinceLastMsg = now.difference(lastMsg.createdAt).inDays;

      // 最近7天消息数
      final messagesLast7Days = messages
          .where((m) => now.difference(m.createdAt).inDays <= 7)
          .length;

      // 最近30天消息数
      final messagesLast30Days = messages
          .where((m) => now.difference(m.createdAt).inDays <= 30)
          .length;

      // 回复率计算
      final replyRatio = _calculateReplyRatio(messages, currentUserId);

      // 3. 计算健康分数
      final score = _calculateScore(
        daysSinceLastMsg: daysSinceLastMsg,
        messagesLast30Days: messagesLast30Days,
        replyRatio: replyRatio,
      );

      // 4. 判断状态
      final status = RelationshipStatus.fromScore(score, daysSinceLastMsg);

      // 5. 生成原因说明
      final reason = _generateReason(
        peerName: peerInfo['name'] ?? '对方',
        daysSinceLastMsg: daysSinceLastMsg,
        messagesLast7Days: messagesLast7Days,
      );

      // 6. 生成操作建议
      final suggestion = _generateSuggestion(status, peerInfo['name'] ?? 'TA');

      return Relationship(
        userId: peerInfo['id'] ?? '',
        conversationId: conversation.id,
        name: peerInfo['name'] ?? '未知',
        avatar: peerInfo['avatar'],
        avatarColor: peerInfo['avatarColor'],
        score: score,
        status: status,
        reason: reason,
        suggestion: suggestion,
        lastInteraction: lastMsg.createdAt,
        daysSinceInteraction: daysSinceLastMsg,
        messagesLast7Days: messagesLast7Days,
        messagesLast30Days: messagesLast30Days,
        replyRatio: replyRatio,
      );
    } catch (e) {
      debugPrint('计算关系健康分失败: $e');
      return null;
    }
  }

  /// 获取对方信息
  static Future<Map<String, dynamic>?> _getPeerInfo(
    Conversation conversation,
    Dio apiClient,
  ) async {
    try {
      // 从会话获取对方信息
      // 私聊会话：name是对方昵称，avatar是对方头像
      final peerName = conversation.name ?? '对方';
      final peerAvatar = conversation.avatar;

      // 生成头像背景色（基于名字哈希）
      final avatarColor = _generateAvatarColor(peerName);

      return {
        'id': conversation.id, // 会话ID作为临时标识
        'name': peerName,
        'avatar': peerAvatar,
        'avatarColor': avatarColor,
      };
    } catch (e) {
      debugPrint('获取对方信息失败: $e');
      return null;
    }
  }

  /// 生成头像背景色（返回十六进制字符串）
  static String _generateAvatarColor(String name) {
    final colors = [
      '0xFF7A4C5B', // 晴
      '0xFF3E6B6B', // 陈
      '0xFF8A6A3B', // 老
      '0xFF5B7A4C',
      '0xFF4C5B7A',
      '0xFF7A5B4C',
      '0xFF6B3E6B',
      '0xFF3E6B5B',
    ];

    if (name.isEmpty) return colors[0];

    final hash = name.codeUnits.reduce((a, b) => a + b);
    return colors[hash % colors.length];
  }

  /// 计算回复率
  static double _calculateReplyRatio(List<Message> messages, String currentUserId) {
    if (messages.isEmpty) return 0.0;

    int myMessages = 0;
    int peerMessages = 0;

    for (final msg in messages) {
      if (msg.senderUid == currentUserId) {
        myMessages++;
      } else {
        peerMessages++;
      }
    }

    if (peerMessages == 0) return 0.0;
    if (myMessages == 0) return 0.0;

    // 理想回复率是 1:1，即双方消息数相近
    final ratio = myMessages / (myMessages + peerMessages);
    // 越接近 0.5 越好
    return 1.0 - (ratio - 0.5).abs() * 2;
  }

  /// 计算健康分数 (0-100)
  static int _calculateScore({
    required int daysSinceLastMsg,
    required int messagesLast30Days,
    required double replyRatio,
  }) {
    // 1. 时间衰减（权重 50%）
    // 0天=100, 7天=75, 14天=50, 21天=25, 30天=0
    final timeScore = daysSinceLastMsg == 0
        ? 100
        : max(0, 100 - daysSinceLastMsg * 3.5);

    // 2. 互动频率（权重 30%）
    // 30天内：0条=0, 10条=33, 20条=67, 30+条=100
    final freqScore = messagesLast30Days >= 30
        ? 100
        : messagesLast30Days * 3.3;

    // 3. 互惠度（权重 20%）
    final reciprocityScore = replyRatio * 100;

    // 综合得分
    final totalScore =
        timeScore * 0.5 + freqScore * 0.3 + reciprocityScore * 0.2;

    return totalScore.round().clamp(0, 100);
  }

  /// 生成原因说明
  static String _generateReason({
    required String peerName,
    required int daysSinceLastMsg,
    required int messagesLast7Days,
  }) {
    final parts = <String>[];

    // 时间因素
    if (daysSinceLastMsg >= 14) {
      parts.add('$daysSinceLastMsg 天未深聊');
    } else if (daysSinceLastMsg >= 7) {
      parts.add('最近一周互动减少');
    }

    // 频率变化
    if (messagesLast7Days == 0) {
      parts.add('本周无互动');
    } else if (messagesLast7Days < 3) {
      parts.add('互动频率较低');
    }

    // 如果没有明显问题
    if (parts.isEmpty) {
      parts.add('关系良好');
    }

    return parts.join(' · ');
  }

  /// 生成操作建议（固定文案）
  static String _generateSuggestion(RelationshipStatus status, String peerName) {
    switch (status) {
      case RelationshipStatus.warning:
        return '去聊聊';
      case RelationshipStatus.attention:
        return '去问候';
      case RelationshipStatus.fading:
        return '去捧场';
      case RelationshipStatus.intimate:
        return '继续保持';
    }
  }

  /// 生成AI建议文案（固定模板）
  static String generateAISuggestion(Relationship relationship) {
    final templates = {
      RelationshipStatus.warning:
          '分身已起草一段结合你们过往情谊的问候，比普通的问候更打动人。或约TA下周聚聚——很久没见了。',
      RelationshipStatus.attention:
          '分身建议主动问候TA最近的近况，保持关系温度。',
      RelationshipStatus.fading:
          '分身建议分享一些有趣的内容，重新激活互动。',
      RelationshipStatus.intimate:
          '继续保持，你们的关系很健康！',
    };

    final template = templates[relationship.status] ?? templates[RelationshipStatus.intimate]!;
    return template.replaceAll('TA', relationship.name);
  }
}