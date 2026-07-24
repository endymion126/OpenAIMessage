/// 本地数据库
/// 
/// 使用 Drift (SQLite ORM) 存储消息缓存
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'local_database.g.dart';

/// 消息表
class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get conversationId => text()();
  IntColumn get seq => integer()();
  TextColumn get senderType => text()();
  TextColumn get senderUid => text().nullable()();
  TextColumn get agentId => text().nullable()();
  TextColumn get bodyType => text()();
  TextColumn get bodyContent => text().nullable()();
  TextColumn get bodyUrl => text().nullable()();
  TextColumn get bodyThumbnail => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get status => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
  
  @override
  List<Set<Column>>? get uniqueKeys => [
    {conversationId, seq},
  ];
}

/// 会话最后消息表（用于缓存）
class ConversationLastMessages extends Table {
  TextColumn get conversationId => text()();
  TextColumn get lastMessageId => text()();
  IntColumn get lastSeq => integer()();
  TextColumn get lastMessage => text().nullable()();
  DateTimeColumn get lastMessageTime => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {conversationId};
}

@DriftDatabase(tables: [Messages, ConversationLastMessages])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // 版本升级逻辑
      },
    );
  }
}

/// 打开数据库连接
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'aimessage.db'));
    return NativeDatabase.createInBackground(file);
  });
}