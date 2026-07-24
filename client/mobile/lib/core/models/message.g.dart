// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Message _$MessageFromJson(Map<String, dynamic> json) => Message(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      seq: (json['seq'] as num).toInt(),
      senderType: json['sender_type'] as String,
      senderUid: json['sender_uid'] as String?,
      agentId: json['agent_id'] as String?,
      body: MessageBody.fromJson(json['body'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['created_at'] as String),
      status: $enumDecodeNullable(_$MessageStatusEnumMap, json['status']) ??
          MessageStatus.sent,
      readBy: (json['readBy'] as List<dynamic>?)
          ?.map((e) => MessageReadBy.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$MessageToJson(Message instance) => <String, dynamic>{
      'id': instance.id,
      'conversation_id': instance.conversationId,
      'seq': instance.seq,
      'sender_type': instance.senderType,
      'sender_uid': instance.senderUid,
      'agent_id': instance.agentId,
      'body': instance.body,
      'created_at': instance.createdAt.toIso8601String(),
      'status': _$MessageStatusEnumMap[instance.status]!,
      'readBy': instance.readBy,
    };

const _$MessageStatusEnumMap = {
  MessageStatus.sending: 'sending',
  MessageStatus.sent: 'sent',
  MessageStatus.delivered: 'delivered',
  MessageStatus.read: 'read',
  MessageStatus.failed: 'failed',
};

MessageBody _$MessageBodyFromJson(Map<String, dynamic> json) => MessageBody(
      type: json['type'] as String,
      content: json['content'] as String?,
      url: json['url'] as String?,
      thumbnail: json['thumbnail'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$MessageBodyToJson(MessageBody instance) =>
    <String, dynamic>{
      'type': instance.type,
      'content': instance.content,
      'url': instance.url,
      'thumbnail': instance.thumbnail,
      'metadata': instance.metadata,
    };
