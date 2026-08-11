import 'package:flutter/material.dart';

/// 社交事件类型
enum SocialEventType {
  birthday('生日', Color(0xFFD97B6C)),     // 朱红色
  milestone('里程碑', Color(0xFFE8A050)),  // 金色
  activity('活动', Color(0xFF7B9B8A)),     // 松绿色
  reminder('提醒', Color(0xFF7B9B8A)),     // 松绿色
  ;

  final String label;
  final Color color;
  const SocialEventType(this.label, this.color);

  static SocialEventType fromString(String value) {
    return SocialEventType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SocialEventType.reminder,
    );
  }
}

/// 社交事件
class SocialEvent {
  final String id;
  final SocialEventType type;
  final String title;
  final String? description;
  final DateTime eventDate;
  final String? peerId;        // 相关好友ID
  final String? peerName;      // 相关好友名字
  final String? conversationId; // 来源会话
  
  // 提醒设置
  final int remindDaysBefore;  // 提前几天提醒
  final bool isReminded;       // 是否已提醒
  
  // 来源信息
  final String source;         // "聊天记录"、"手动添加"
  final DateTime? sourceDate;  // 来源日期
  final bool isRecurring;      // 是否每年重复（生日）
  
  // AI相关
  final bool isAIExtracted;    // 是否AI提取
  final String? aiSuggestion;  // AI建议文案

  SocialEvent({
    required this.id,
    required this.type,
    required this.title,
    this.description,
    required this.eventDate,
    this.peerId,
    this.peerName,
    this.conversationId,
    this.remindDaysBefore = 3,
    this.isReminded = false,
    this.source = '手动添加',
    this.sourceDate,
    this.isRecurring = false,
    this.isAIExtracted = false,
    this.aiSuggestion,
  });

  factory SocialEvent.fromJson(Map<String, dynamic> json) {
    return SocialEvent(
      id: json['id'] as String,
      type: SocialEventType.fromString(json['type'] as String),
      title: json['title'] as String,
      description: json['description'] as String?,
      eventDate: DateTime.parse(json['event_date'] as String),
      peerId: json['peer_id'] as String?,
      peerName: json['peer_name'] as String?,
      conversationId: json['conversation_id'] as String?,
      remindDaysBefore: json['remind_days_before'] as int? ?? 3,
      isReminded: json['is_reminded'] as bool? ?? false,
      source: json['source'] as String? ?? '手动添加',
      sourceDate: json['source_date'] != null 
          ? DateTime.parse(json['source_date'] as String) 
          : null,
      isRecurring: json['is_recurring'] as bool? ?? false,
      isAIExtracted: json['is_ai_extracted'] as bool? ?? false,
      aiSuggestion: json['ai_suggestion'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'description': description,
      'event_date': eventDate.toIso8601String().split('T').first,
      'peer_id': peerId,
      'peer_name': peerName,
      'conversation_id': conversationId,
      'remind_days_before': remindDaysBefore,
      'is_reminded': isReminded,
      'source': source,
      'source_date': sourceDate?.toIso8601String().split('T').first,
      'is_recurring': isRecurring,
      'is_ai_extracted': isAIExtracted,
      'ai_suggestion': aiSuggestion,
    };
  }

  /// 获取相对日期描述
  String getRelativeDateText() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDay = DateTime(eventDate.year, eventDate.month, eventDate.day);
    final diff = eventDay.difference(today).inDays;
    
    if (diff == 0) return '今天';
    if (diff == 1) return '明天';
    if (diff == -1) return '昨天';
    if (diff > 0 && diff <= 6) {
      final weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      return weekdays[eventDate.weekday - 1];
    }
    if (diff > 6 && diff <= 13) return '下周${['一', '二', '三', '四', '五', '六', '日'][eventDate.weekday - 1]}';
    return '${eventDate.month}月${eventDate.day}日';
  }

  SocialEvent copyWith({
    String? id,
    SocialEventType? type,
    String? title,
    String? description,
    DateTime? eventDate,
    String? peerId,
    String? peerName,
    String? conversationId,
    int? remindDaysBefore,
    bool? isReminded,
    String? source,
    DateTime? sourceDate,
    bool? isRecurring,
    bool? isAIExtracted,
    String? aiSuggestion,
  }) {
    return SocialEvent(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      eventDate: eventDate ?? this.eventDate,
      peerId: peerId ?? this.peerId,
      peerName: peerName ?? this.peerName,
      conversationId: conversationId ?? this.conversationId,
      remindDaysBefore: remindDaysBefore ?? this.remindDaysBefore,
      isReminded: isReminded ?? this.isReminded,
      source: source ?? this.source,
      sourceDate: sourceDate ?? this.sourceDate,
      isRecurring: isRecurring ?? this.isRecurring,
      isAIExtracted: isAIExtracted ?? this.isAIExtracted,
      aiSuggestion: aiSuggestion ?? this.aiSuggestion,
    );
  }
}