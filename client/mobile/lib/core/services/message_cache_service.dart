/// 消息缓存服务
/// 
/// 负责 SQLite 本地缓存的消息读写
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_database.dart';
import '../models/message.dart' as models;

class MessageCacheService {
  final LocalDatabase _db;

  MessageCacheService(this._db);

  /// 获取会话消息（从缓存）
  Future<List<models.Message>> getMessages(
    String conversationId, {
    int? limit,
    int? beforeSeq,
  }) async {
    final query = _db.select(_db.messages)
      ..where((t) => t.conversationId.equals(conversationId));
    
    if (beforeSeq != null) {
      query.where((t) => t.seq.isSmallerThanValue(beforeSeq));
    }
    
    query.orderBy([(t) => OrderingTerm.desc(t.seq)]);
    
    if (limit != null) {
      query.limit(limit);
    }
    
    final rows = await query.get();
    return rows.map(_rowToMessage).toList();
  }

  /// 保存消息到缓存
  Future<void> saveMessage(models.Message message) async {
    await _db.into(_db.messages).insertOnConflictUpdate(_messageToRow(message));
  }

  /// 批量保存消息
  Future<void> saveMessages(List<models.Message> messages) async {
    await _db.batch((b) {
      b.insertAllOnConflictUpdate(
        _db.messages,
        messages.map(_messageToRow).toList(),
      );
    });
  }

  /// 删除会话所有消息
  Future<void> deleteMessages(String conversationId) async {
    await (_db.delete(_db.messages)
          ..where((t) => t.conversationId.equals(conversationId)))
        .go();
  }

  /// 更新会话最后消息缓存
  Future<void> updateConversationLastMessage(
    String conversationId,
    String lastMessageId,
    int lastSeq,
    String? lastMessage,
    DateTime lastMessageTime,
  ) async {
    await _db.into(_db.conversationLastMessages).insertOnConflictUpdate(
      ConversationLastMessagesCompanion(
        conversationId: Value(conversationId),
        lastMessageId: Value(lastMessageId),
        lastSeq: Value(lastSeq),
        lastMessage: Value(lastMessage),
        lastMessageTime: Value(lastMessageTime),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// 获取会话最后消息缓存
  Future<ConversationLastMessage?> getLastMessage(String conversationId) async {
    return (_db.select(_db.conversationLastMessages)
          ..where((t) => t.conversationId.equals(conversationId)))
        .getSingleOrNull();
  }

  /// 清空所有缓存
  Future<void> clearAll() async {
    await _db.delete(_db.messages).go();
    await _db.delete(_db.conversationLastMessages).go();
  }

  /// 将数据库行转换为 Message 对象
  models.Message _rowToMessage(Message row) {
    return models.Message(
      id: row.id,
      conversationId: row.conversationId,
      seq: row.seq,
      senderType: row.senderType,
      senderUid: row.senderUid,
      agentId: row.agentId,
      body: models.MessageBody(
        type: row.bodyType,
        content: row.bodyContent,
        url: row.bodyUrl,
        thumbnail: row.bodyThumbnail,
      ),
      createdAt: row.createdAt,
      status: models.MessageStatus.values.firstWhere(
        (e) => e.name == row.status,
        orElse: () => models.MessageStatus.sent,
      ),
    );
  }

  /// 将 Message 对象转换为数据库行
  MessagesCompanion _messageToRow(models.Message msg) {
    return MessagesCompanion(
      id: Value(msg.id),
      conversationId: Value(msg.conversationId),
      seq: Value(msg.seq),
      senderType: Value(msg.senderType),
      senderUid: Value(msg.senderUid),
      agentId: Value(msg.agentId),
      bodyType: Value(msg.body.type),
      bodyContent: Value(msg.body.content),
      bodyUrl: Value(msg.body.url),
      bodyThumbnail: Value(msg.body.thumbnail),
      createdAt: Value(msg.createdAt),
      status: Value(msg.status.name),
      updatedAt: Value(DateTime.now()),
    );
  }
}

/// Provider
final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  return LocalDatabase();
});

final messageCacheProvider = Provider<MessageCacheService>((ref) {
  return MessageCacheService(ref.watch(localDatabaseProvider));
});