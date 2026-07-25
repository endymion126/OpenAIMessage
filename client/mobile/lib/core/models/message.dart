import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';

part 'message.g.dart';

/// 消息模型
@JsonSerializable()
class Message {
  final String id;
  
  @JsonKey(name: 'conversation_id')
  final String conversationId;  // 必须字段
  
  final int seq;
  
  @JsonKey(name: 'sender_type')
  final String senderType; // human, agent
  
  @JsonKey(name: 'sender_uid')
  final String? senderUid;
  
  @JsonKey(name: 'sender_name')
  final String? senderName;  // 新增：发送者昵称
  
  @JsonKey(name: 'sender_avatar')
  final String? senderAvatar;  // 新增：发送者头像
  
  @JsonKey(name: 'agent_id')
  final String? agentId;
  
  final MessageBody body;
  
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  
  final MessageStatus status;
  
  /// 已读用户列表（可选，用于显示已读状态）
  final List<MessageReadBy>? readBy;

  Message({
    required this.id,
    required this.conversationId,  // 必须字段
    required this.seq,
    required this.senderType,
    this.senderUid,
    this.senderName,    // 新增
    this.senderAvatar,  // 新增
    this.agentId,
    required this.body,
    required this.createdAt,
    this.status = MessageStatus.sent,
    this.readBy,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    debugPrint('🔍 解析消息数据: id=${json['id']}, sender_name=${json['sender_name']}, sender_avatar=${json['sender_avatar']}');
    
    try {
      final msg = _$MessageFromJson(json);
      
      // 手动解析 readBy 字段
      List<MessageReadBy>? readBy;
      if (json['read_by'] != null) {
        readBy = (json['read_by'] as List)
            .map((e) => MessageReadBy.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      
      debugPrint('✅ 消息解析成功: id=${msg.id}, seq=${msg.seq}');
      return Message(
        id: msg.id,
        conversationId: msg.conversationId,
        seq: msg.seq,
        senderType: msg.senderType,
        senderUid: msg.senderUid,
        senderName: json['sender_name'] as String?,    // 新增
        senderAvatar: json['sender_avatar'] as String?,  // 新增
        agentId: msg.agentId,
        body: msg.body,
        createdAt: msg.createdAt,
        status: msg.status,
        readBy: readBy,
      );
    } catch (e, stackTrace) {
      debugPrint('❌ 消息解析失败: $e');
      debugPrint('❌ 失败的数据: $json');
      debugPrint('❌ 堆栈: $stackTrace');
      rethrow;
    }
  }
  
  Map<String, dynamic> toJson() => _$MessageToJson(this);

  /// 是否是我发送的
  bool isMe(String? currentUserId) => senderUid != null && senderUid == currentUserId;

  /// 是否是 AI 发送的
  bool get isAgent => senderType == 'agent';
}

/// 消息体
@JsonSerializable()
class MessageBody {
  final String type; // text, image, video, card
  final String? content;
  final String? url;
  final String? thumbnail;
  final Map<String, dynamic>? metadata;

  MessageBody({
    required this.type,
    this.content,
    this.url,
    this.thumbnail,
    this.metadata,
  });

  factory MessageBody.fromJson(Map<String, dynamic> json) =>
      _$MessageBodyFromJson(json);
  
  Map<String, dynamic> toJson() => _$MessageBodyToJson(this);
}

/// 消息状态
enum MessageStatus {
  sending,
  sent,
  delivered,
  read,
  failed,
}

/// 已读记录
class MessageReadBy {
  final String userId;
  final DateTime readAt;

  MessageReadBy({required this.userId, required this.readAt});

  factory MessageReadBy.fromJson(Map<String, dynamic> json) {
    return MessageReadBy(
      userId: json['user_id'] as String,
      readAt: DateTime.parse(json['read_at'] as String),
    );
  }
  
  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'read_at': readAt.toIso8601String(),
  };
}