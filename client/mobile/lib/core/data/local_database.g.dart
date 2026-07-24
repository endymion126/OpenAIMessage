// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_database.dart';

// ignore_for_file: type=lint
class $MessagesTable extends Messages with TableInfo<$MessagesTable, Message> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _conversationIdMeta =
      const VerificationMeta('conversationId');
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
      'conversation_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
      'seq', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _senderTypeMeta =
      const VerificationMeta('senderType');
  @override
  late final GeneratedColumn<String> senderType = GeneratedColumn<String>(
      'sender_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _senderUidMeta =
      const VerificationMeta('senderUid');
  @override
  late final GeneratedColumn<String> senderUid = GeneratedColumn<String>(
      'sender_uid', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _agentIdMeta =
      const VerificationMeta('agentId');
  @override
  late final GeneratedColumn<String> agentId = GeneratedColumn<String>(
      'agent_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bodyTypeMeta =
      const VerificationMeta('bodyType');
  @override
  late final GeneratedColumn<String> bodyType = GeneratedColumn<String>(
      'body_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bodyContentMeta =
      const VerificationMeta('bodyContent');
  @override
  late final GeneratedColumn<String> bodyContent = GeneratedColumn<String>(
      'body_content', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bodyUrlMeta =
      const VerificationMeta('bodyUrl');
  @override
  late final GeneratedColumn<String> bodyUrl = GeneratedColumn<String>(
      'body_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bodyThumbnailMeta =
      const VerificationMeta('bodyThumbnail');
  @override
  late final GeneratedColumn<String> bodyThumbnail = GeneratedColumn<String>(
      'body_thumbnail', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        conversationId,
        seq,
        senderType,
        senderUid,
        agentId,
        bodyType,
        bodyContent,
        bodyUrl,
        bodyThumbnail,
        createdAt,
        status,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(Insertable<Message> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
          _conversationIdMeta,
          conversationId.isAcceptableOrUnknown(
              data['conversation_id']!, _conversationIdMeta));
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('seq')) {
      context.handle(
          _seqMeta, seq.isAcceptableOrUnknown(data['seq']!, _seqMeta));
    } else if (isInserting) {
      context.missing(_seqMeta);
    }
    if (data.containsKey('sender_type')) {
      context.handle(
          _senderTypeMeta,
          senderType.isAcceptableOrUnknown(
              data['sender_type']!, _senderTypeMeta));
    } else if (isInserting) {
      context.missing(_senderTypeMeta);
    }
    if (data.containsKey('sender_uid')) {
      context.handle(_senderUidMeta,
          senderUid.isAcceptableOrUnknown(data['sender_uid']!, _senderUidMeta));
    }
    if (data.containsKey('agent_id')) {
      context.handle(_agentIdMeta,
          agentId.isAcceptableOrUnknown(data['agent_id']!, _agentIdMeta));
    }
    if (data.containsKey('body_type')) {
      context.handle(_bodyTypeMeta,
          bodyType.isAcceptableOrUnknown(data['body_type']!, _bodyTypeMeta));
    } else if (isInserting) {
      context.missing(_bodyTypeMeta);
    }
    if (data.containsKey('body_content')) {
      context.handle(
          _bodyContentMeta,
          bodyContent.isAcceptableOrUnknown(
              data['body_content']!, _bodyContentMeta));
    }
    if (data.containsKey('body_url')) {
      context.handle(_bodyUrlMeta,
          bodyUrl.isAcceptableOrUnknown(data['body_url']!, _bodyUrlMeta));
    }
    if (data.containsKey('body_thumbnail')) {
      context.handle(
          _bodyThumbnailMeta,
          bodyThumbnail.isAcceptableOrUnknown(
              data['body_thumbnail']!, _bodyThumbnailMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {conversationId, seq},
      ];
  @override
  Message map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Message(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      conversationId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}conversation_id'])!,
      seq: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}seq'])!,
      senderType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender_type'])!,
      senderUid: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender_uid']),
      agentId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}agent_id']),
      bodyType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body_type'])!,
      bodyContent: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body_content']),
      bodyUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body_url']),
      bodyThumbnail: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body_thumbnail']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }
}

class Message extends DataClass implements Insertable<Message> {
  final String id;
  final String conversationId;
  final int seq;
  final String senderType;
  final String? senderUid;
  final String? agentId;
  final String bodyType;
  final String? bodyContent;
  final String? bodyUrl;
  final String? bodyThumbnail;
  final DateTime createdAt;
  final String status;
  final DateTime updatedAt;
  const Message(
      {required this.id,
      required this.conversationId,
      required this.seq,
      required this.senderType,
      this.senderUid,
      this.agentId,
      required this.bodyType,
      this.bodyContent,
      this.bodyUrl,
      this.bodyThumbnail,
      required this.createdAt,
      required this.status,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['conversation_id'] = Variable<String>(conversationId);
    map['seq'] = Variable<int>(seq);
    map['sender_type'] = Variable<String>(senderType);
    if (!nullToAbsent || senderUid != null) {
      map['sender_uid'] = Variable<String>(senderUid);
    }
    if (!nullToAbsent || agentId != null) {
      map['agent_id'] = Variable<String>(agentId);
    }
    map['body_type'] = Variable<String>(bodyType);
    if (!nullToAbsent || bodyContent != null) {
      map['body_content'] = Variable<String>(bodyContent);
    }
    if (!nullToAbsent || bodyUrl != null) {
      map['body_url'] = Variable<String>(bodyUrl);
    }
    if (!nullToAbsent || bodyThumbnail != null) {
      map['body_thumbnail'] = Variable<String>(bodyThumbnail);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['status'] = Variable<String>(status);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      id: Value(id),
      conversationId: Value(conversationId),
      seq: Value(seq),
      senderType: Value(senderType),
      senderUid: senderUid == null && nullToAbsent
          ? const Value.absent()
          : Value(senderUid),
      agentId: agentId == null && nullToAbsent
          ? const Value.absent()
          : Value(agentId),
      bodyType: Value(bodyType),
      bodyContent: bodyContent == null && nullToAbsent
          ? const Value.absent()
          : Value(bodyContent),
      bodyUrl: bodyUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(bodyUrl),
      bodyThumbnail: bodyThumbnail == null && nullToAbsent
          ? const Value.absent()
          : Value(bodyThumbnail),
      createdAt: Value(createdAt),
      status: Value(status),
      updatedAt: Value(updatedAt),
    );
  }

  factory Message.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Message(
      id: serializer.fromJson<String>(json['id']),
      conversationId: serializer.fromJson<String>(json['conversationId']),
      seq: serializer.fromJson<int>(json['seq']),
      senderType: serializer.fromJson<String>(json['senderType']),
      senderUid: serializer.fromJson<String?>(json['senderUid']),
      agentId: serializer.fromJson<String?>(json['agentId']),
      bodyType: serializer.fromJson<String>(json['bodyType']),
      bodyContent: serializer.fromJson<String?>(json['bodyContent']),
      bodyUrl: serializer.fromJson<String?>(json['bodyUrl']),
      bodyThumbnail: serializer.fromJson<String?>(json['bodyThumbnail']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      status: serializer.fromJson<String>(json['status']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'conversationId': serializer.toJson<String>(conversationId),
      'seq': serializer.toJson<int>(seq),
      'senderType': serializer.toJson<String>(senderType),
      'senderUid': serializer.toJson<String?>(senderUid),
      'agentId': serializer.toJson<String?>(agentId),
      'bodyType': serializer.toJson<String>(bodyType),
      'bodyContent': serializer.toJson<String?>(bodyContent),
      'bodyUrl': serializer.toJson<String?>(bodyUrl),
      'bodyThumbnail': serializer.toJson<String?>(bodyThumbnail),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'status': serializer.toJson<String>(status),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Message copyWith(
          {String? id,
          String? conversationId,
          int? seq,
          String? senderType,
          Value<String?> senderUid = const Value.absent(),
          Value<String?> agentId = const Value.absent(),
          String? bodyType,
          Value<String?> bodyContent = const Value.absent(),
          Value<String?> bodyUrl = const Value.absent(),
          Value<String?> bodyThumbnail = const Value.absent(),
          DateTime? createdAt,
          String? status,
          DateTime? updatedAt}) =>
      Message(
        id: id ?? this.id,
        conversationId: conversationId ?? this.conversationId,
        seq: seq ?? this.seq,
        senderType: senderType ?? this.senderType,
        senderUid: senderUid.present ? senderUid.value : this.senderUid,
        agentId: agentId.present ? agentId.value : this.agentId,
        bodyType: bodyType ?? this.bodyType,
        bodyContent: bodyContent.present ? bodyContent.value : this.bodyContent,
        bodyUrl: bodyUrl.present ? bodyUrl.value : this.bodyUrl,
        bodyThumbnail:
            bodyThumbnail.present ? bodyThumbnail.value : this.bodyThumbnail,
        createdAt: createdAt ?? this.createdAt,
        status: status ?? this.status,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  Message copyWithCompanion(MessagesCompanion data) {
    return Message(
      id: data.id.present ? data.id.value : this.id,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      seq: data.seq.present ? data.seq.value : this.seq,
      senderType:
          data.senderType.present ? data.senderType.value : this.senderType,
      senderUid: data.senderUid.present ? data.senderUid.value : this.senderUid,
      agentId: data.agentId.present ? data.agentId.value : this.agentId,
      bodyType: data.bodyType.present ? data.bodyType.value : this.bodyType,
      bodyContent:
          data.bodyContent.present ? data.bodyContent.value : this.bodyContent,
      bodyUrl: data.bodyUrl.present ? data.bodyUrl.value : this.bodyUrl,
      bodyThumbnail: data.bodyThumbnail.present
          ? data.bodyThumbnail.value
          : this.bodyThumbnail,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      status: data.status.present ? data.status.value : this.status,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Message(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('seq: $seq, ')
          ..write('senderType: $senderType, ')
          ..write('senderUid: $senderUid, ')
          ..write('agentId: $agentId, ')
          ..write('bodyType: $bodyType, ')
          ..write('bodyContent: $bodyContent, ')
          ..write('bodyUrl: $bodyUrl, ')
          ..write('bodyThumbnail: $bodyThumbnail, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      conversationId,
      seq,
      senderType,
      senderUid,
      agentId,
      bodyType,
      bodyContent,
      bodyUrl,
      bodyThumbnail,
      createdAt,
      status,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Message &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.seq == this.seq &&
          other.senderType == this.senderType &&
          other.senderUid == this.senderUid &&
          other.agentId == this.agentId &&
          other.bodyType == this.bodyType &&
          other.bodyContent == this.bodyContent &&
          other.bodyUrl == this.bodyUrl &&
          other.bodyThumbnail == this.bodyThumbnail &&
          other.createdAt == this.createdAt &&
          other.status == this.status &&
          other.updatedAt == this.updatedAt);
}

class MessagesCompanion extends UpdateCompanion<Message> {
  final Value<String> id;
  final Value<String> conversationId;
  final Value<int> seq;
  final Value<String> senderType;
  final Value<String?> senderUid;
  final Value<String?> agentId;
  final Value<String> bodyType;
  final Value<String?> bodyContent;
  final Value<String?> bodyUrl;
  final Value<String?> bodyThumbnail;
  final Value<DateTime> createdAt;
  final Value<String> status;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MessagesCompanion({
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.seq = const Value.absent(),
    this.senderType = const Value.absent(),
    this.senderUid = const Value.absent(),
    this.agentId = const Value.absent(),
    this.bodyType = const Value.absent(),
    this.bodyContent = const Value.absent(),
    this.bodyUrl = const Value.absent(),
    this.bodyThumbnail = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.status = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesCompanion.insert({
    required String id,
    required String conversationId,
    required int seq,
    required String senderType,
    this.senderUid = const Value.absent(),
    this.agentId = const Value.absent(),
    required String bodyType,
    this.bodyContent = const Value.absent(),
    this.bodyUrl = const Value.absent(),
    this.bodyThumbnail = const Value.absent(),
    required DateTime createdAt,
    required String status,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        conversationId = Value(conversationId),
        seq = Value(seq),
        senderType = Value(senderType),
        bodyType = Value(bodyType),
        createdAt = Value(createdAt),
        status = Value(status),
        updatedAt = Value(updatedAt);
  static Insertable<Message> custom({
    Expression<String>? id,
    Expression<String>? conversationId,
    Expression<int>? seq,
    Expression<String>? senderType,
    Expression<String>? senderUid,
    Expression<String>? agentId,
    Expression<String>? bodyType,
    Expression<String>? bodyContent,
    Expression<String>? bodyUrl,
    Expression<String>? bodyThumbnail,
    Expression<DateTime>? createdAt,
    Expression<String>? status,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (seq != null) 'seq': seq,
      if (senderType != null) 'sender_type': senderType,
      if (senderUid != null) 'sender_uid': senderUid,
      if (agentId != null) 'agent_id': agentId,
      if (bodyType != null) 'body_type': bodyType,
      if (bodyContent != null) 'body_content': bodyContent,
      if (bodyUrl != null) 'body_url': bodyUrl,
      if (bodyThumbnail != null) 'body_thumbnail': bodyThumbnail,
      if (createdAt != null) 'created_at': createdAt,
      if (status != null) 'status': status,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesCompanion copyWith(
      {Value<String>? id,
      Value<String>? conversationId,
      Value<int>? seq,
      Value<String>? senderType,
      Value<String?>? senderUid,
      Value<String?>? agentId,
      Value<String>? bodyType,
      Value<String?>? bodyContent,
      Value<String?>? bodyUrl,
      Value<String?>? bodyThumbnail,
      Value<DateTime>? createdAt,
      Value<String>? status,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return MessagesCompanion(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      seq: seq ?? this.seq,
      senderType: senderType ?? this.senderType,
      senderUid: senderUid ?? this.senderUid,
      agentId: agentId ?? this.agentId,
      bodyType: bodyType ?? this.bodyType,
      bodyContent: bodyContent ?? this.bodyContent,
      bodyUrl: bodyUrl ?? this.bodyUrl,
      bodyThumbnail: bodyThumbnail ?? this.bodyThumbnail,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (senderType.present) {
      map['sender_type'] = Variable<String>(senderType.value);
    }
    if (senderUid.present) {
      map['sender_uid'] = Variable<String>(senderUid.value);
    }
    if (agentId.present) {
      map['agent_id'] = Variable<String>(agentId.value);
    }
    if (bodyType.present) {
      map['body_type'] = Variable<String>(bodyType.value);
    }
    if (bodyContent.present) {
      map['body_content'] = Variable<String>(bodyContent.value);
    }
    if (bodyUrl.present) {
      map['body_url'] = Variable<String>(bodyUrl.value);
    }
    if (bodyThumbnail.present) {
      map['body_thumbnail'] = Variable<String>(bodyThumbnail.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesCompanion(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('seq: $seq, ')
          ..write('senderType: $senderType, ')
          ..write('senderUid: $senderUid, ')
          ..write('agentId: $agentId, ')
          ..write('bodyType: $bodyType, ')
          ..write('bodyContent: $bodyContent, ')
          ..write('bodyUrl: $bodyUrl, ')
          ..write('bodyThumbnail: $bodyThumbnail, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConversationLastMessagesTable extends ConversationLastMessages
    with TableInfo<$ConversationLastMessagesTable, ConversationLastMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationLastMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _conversationIdMeta =
      const VerificationMeta('conversationId');
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
      'conversation_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lastMessageIdMeta =
      const VerificationMeta('lastMessageId');
  @override
  late final GeneratedColumn<String> lastMessageId = GeneratedColumn<String>(
      'last_message_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lastSeqMeta =
      const VerificationMeta('lastSeq');
  @override
  late final GeneratedColumn<int> lastSeq = GeneratedColumn<int>(
      'last_seq', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastMessageMeta =
      const VerificationMeta('lastMessage');
  @override
  late final GeneratedColumn<String> lastMessage = GeneratedColumn<String>(
      'last_message', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _lastMessageTimeMeta =
      const VerificationMeta('lastMessageTime');
  @override
  late final GeneratedColumn<DateTime> lastMessageTime =
      GeneratedColumn<DateTime>('last_message_time', aliasedName, false,
          type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        conversationId,
        lastMessageId,
        lastSeq,
        lastMessage,
        lastMessageTime,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversation_last_messages';
  @override
  VerificationContext validateIntegrity(
      Insertable<ConversationLastMessage> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('conversation_id')) {
      context.handle(
          _conversationIdMeta,
          conversationId.isAcceptableOrUnknown(
              data['conversation_id']!, _conversationIdMeta));
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('last_message_id')) {
      context.handle(
          _lastMessageIdMeta,
          lastMessageId.isAcceptableOrUnknown(
              data['last_message_id']!, _lastMessageIdMeta));
    } else if (isInserting) {
      context.missing(_lastMessageIdMeta);
    }
    if (data.containsKey('last_seq')) {
      context.handle(_lastSeqMeta,
          lastSeq.isAcceptableOrUnknown(data['last_seq']!, _lastSeqMeta));
    } else if (isInserting) {
      context.missing(_lastSeqMeta);
    }
    if (data.containsKey('last_message')) {
      context.handle(
          _lastMessageMeta,
          lastMessage.isAcceptableOrUnknown(
              data['last_message']!, _lastMessageMeta));
    }
    if (data.containsKey('last_message_time')) {
      context.handle(
          _lastMessageTimeMeta,
          lastMessageTime.isAcceptableOrUnknown(
              data['last_message_time']!, _lastMessageTimeMeta));
    } else if (isInserting) {
      context.missing(_lastMessageTimeMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {conversationId};
  @override
  ConversationLastMessage map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversationLastMessage(
      conversationId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}conversation_id'])!,
      lastMessageId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}last_message_id'])!,
      lastSeq: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}last_seq'])!,
      lastMessage: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_message']),
      lastMessageTime: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_message_time'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ConversationLastMessagesTable createAlias(String alias) {
    return $ConversationLastMessagesTable(attachedDatabase, alias);
  }
}

class ConversationLastMessage extends DataClass
    implements Insertable<ConversationLastMessage> {
  final String conversationId;
  final String lastMessageId;
  final int lastSeq;
  final String? lastMessage;
  final DateTime lastMessageTime;
  final DateTime updatedAt;
  const ConversationLastMessage(
      {required this.conversationId,
      required this.lastMessageId,
      required this.lastSeq,
      this.lastMessage,
      required this.lastMessageTime,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['conversation_id'] = Variable<String>(conversationId);
    map['last_message_id'] = Variable<String>(lastMessageId);
    map['last_seq'] = Variable<int>(lastSeq);
    if (!nullToAbsent || lastMessage != null) {
      map['last_message'] = Variable<String>(lastMessage);
    }
    map['last_message_time'] = Variable<DateTime>(lastMessageTime);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ConversationLastMessagesCompanion toCompanion(bool nullToAbsent) {
    return ConversationLastMessagesCompanion(
      conversationId: Value(conversationId),
      lastMessageId: Value(lastMessageId),
      lastSeq: Value(lastSeq),
      lastMessage: lastMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(lastMessage),
      lastMessageTime: Value(lastMessageTime),
      updatedAt: Value(updatedAt),
    );
  }

  factory ConversationLastMessage.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversationLastMessage(
      conversationId: serializer.fromJson<String>(json['conversationId']),
      lastMessageId: serializer.fromJson<String>(json['lastMessageId']),
      lastSeq: serializer.fromJson<int>(json['lastSeq']),
      lastMessage: serializer.fromJson<String?>(json['lastMessage']),
      lastMessageTime: serializer.fromJson<DateTime>(json['lastMessageTime']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'conversationId': serializer.toJson<String>(conversationId),
      'lastMessageId': serializer.toJson<String>(lastMessageId),
      'lastSeq': serializer.toJson<int>(lastSeq),
      'lastMessage': serializer.toJson<String?>(lastMessage),
      'lastMessageTime': serializer.toJson<DateTime>(lastMessageTime),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ConversationLastMessage copyWith(
          {String? conversationId,
          String? lastMessageId,
          int? lastSeq,
          Value<String?> lastMessage = const Value.absent(),
          DateTime? lastMessageTime,
          DateTime? updatedAt}) =>
      ConversationLastMessage(
        conversationId: conversationId ?? this.conversationId,
        lastMessageId: lastMessageId ?? this.lastMessageId,
        lastSeq: lastSeq ?? this.lastSeq,
        lastMessage: lastMessage.present ? lastMessage.value : this.lastMessage,
        lastMessageTime: lastMessageTime ?? this.lastMessageTime,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ConversationLastMessage copyWithCompanion(
      ConversationLastMessagesCompanion data) {
    return ConversationLastMessage(
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      lastMessageId: data.lastMessageId.present
          ? data.lastMessageId.value
          : this.lastMessageId,
      lastSeq: data.lastSeq.present ? data.lastSeq.value : this.lastSeq,
      lastMessage:
          data.lastMessage.present ? data.lastMessage.value : this.lastMessage,
      lastMessageTime: data.lastMessageTime.present
          ? data.lastMessageTime.value
          : this.lastMessageTime,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversationLastMessage(')
          ..write('conversationId: $conversationId, ')
          ..write('lastMessageId: $lastMessageId, ')
          ..write('lastSeq: $lastSeq, ')
          ..write('lastMessage: $lastMessage, ')
          ..write('lastMessageTime: $lastMessageTime, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(conversationId, lastMessageId, lastSeq,
      lastMessage, lastMessageTime, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversationLastMessage &&
          other.conversationId == this.conversationId &&
          other.lastMessageId == this.lastMessageId &&
          other.lastSeq == this.lastSeq &&
          other.lastMessage == this.lastMessage &&
          other.lastMessageTime == this.lastMessageTime &&
          other.updatedAt == this.updatedAt);
}

class ConversationLastMessagesCompanion
    extends UpdateCompanion<ConversationLastMessage> {
  final Value<String> conversationId;
  final Value<String> lastMessageId;
  final Value<int> lastSeq;
  final Value<String?> lastMessage;
  final Value<DateTime> lastMessageTime;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ConversationLastMessagesCompanion({
    this.conversationId = const Value.absent(),
    this.lastMessageId = const Value.absent(),
    this.lastSeq = const Value.absent(),
    this.lastMessage = const Value.absent(),
    this.lastMessageTime = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConversationLastMessagesCompanion.insert({
    required String conversationId,
    required String lastMessageId,
    required int lastSeq,
    this.lastMessage = const Value.absent(),
    required DateTime lastMessageTime,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : conversationId = Value(conversationId),
        lastMessageId = Value(lastMessageId),
        lastSeq = Value(lastSeq),
        lastMessageTime = Value(lastMessageTime),
        updatedAt = Value(updatedAt);
  static Insertable<ConversationLastMessage> custom({
    Expression<String>? conversationId,
    Expression<String>? lastMessageId,
    Expression<int>? lastSeq,
    Expression<String>? lastMessage,
    Expression<DateTime>? lastMessageTime,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (conversationId != null) 'conversation_id': conversationId,
      if (lastMessageId != null) 'last_message_id': lastMessageId,
      if (lastSeq != null) 'last_seq': lastSeq,
      if (lastMessage != null) 'last_message': lastMessage,
      if (lastMessageTime != null) 'last_message_time': lastMessageTime,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConversationLastMessagesCompanion copyWith(
      {Value<String>? conversationId,
      Value<String>? lastMessageId,
      Value<int>? lastSeq,
      Value<String?>? lastMessage,
      Value<DateTime>? lastMessageTime,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return ConversationLastMessagesCompanion(
      conversationId: conversationId ?? this.conversationId,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      lastSeq: lastSeq ?? this.lastSeq,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (lastMessageId.present) {
      map['last_message_id'] = Variable<String>(lastMessageId.value);
    }
    if (lastSeq.present) {
      map['last_seq'] = Variable<int>(lastSeq.value);
    }
    if (lastMessage.present) {
      map['last_message'] = Variable<String>(lastMessage.value);
    }
    if (lastMessageTime.present) {
      map['last_message_time'] = Variable<DateTime>(lastMessageTime.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationLastMessagesCompanion(')
          ..write('conversationId: $conversationId, ')
          ..write('lastMessageId: $lastMessageId, ')
          ..write('lastSeq: $lastSeq, ')
          ..write('lastMessage: $lastMessage, ')
          ..write('lastMessageTime: $lastMessageTime, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $MessagesTable messages = $MessagesTable(this);
  late final $ConversationLastMessagesTable conversationLastMessages =
      $ConversationLastMessagesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [messages, conversationLastMessages];
}

typedef $$MessagesTableCreateCompanionBuilder = MessagesCompanion Function({
  required String id,
  required String conversationId,
  required int seq,
  required String senderType,
  Value<String?> senderUid,
  Value<String?> agentId,
  required String bodyType,
  Value<String?> bodyContent,
  Value<String?> bodyUrl,
  Value<String?> bodyThumbnail,
  required DateTime createdAt,
  required String status,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$MessagesTableUpdateCompanionBuilder = MessagesCompanion Function({
  Value<String> id,
  Value<String> conversationId,
  Value<int> seq,
  Value<String> senderType,
  Value<String?> senderUid,
  Value<String?> agentId,
  Value<String> bodyType,
  Value<String?> bodyContent,
  Value<String?> bodyUrl,
  Value<String?> bodyThumbnail,
  Value<DateTime> createdAt,
  Value<String> status,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$MessagesTableFilterComposer
    extends Composer<_$LocalDatabase, $MessagesTable> {
  $$MessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get conversationId => $composableBuilder(
      column: $table.conversationId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get seq => $composableBuilder(
      column: $table.seq, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderType => $composableBuilder(
      column: $table.senderType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderUid => $composableBuilder(
      column: $table.senderUid, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get agentId => $composableBuilder(
      column: $table.agentId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bodyType => $composableBuilder(
      column: $table.bodyType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bodyContent => $composableBuilder(
      column: $table.bodyContent, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bodyUrl => $composableBuilder(
      column: $table.bodyUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bodyThumbnail => $composableBuilder(
      column: $table.bodyThumbnail, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$MessagesTableOrderingComposer
    extends Composer<_$LocalDatabase, $MessagesTable> {
  $$MessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get conversationId => $composableBuilder(
      column: $table.conversationId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get seq => $composableBuilder(
      column: $table.seq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderType => $composableBuilder(
      column: $table.senderType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderUid => $composableBuilder(
      column: $table.senderUid, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get agentId => $composableBuilder(
      column: $table.agentId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bodyType => $composableBuilder(
      column: $table.bodyType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bodyContent => $composableBuilder(
      column: $table.bodyContent, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bodyUrl => $composableBuilder(
      column: $table.bodyUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bodyThumbnail => $composableBuilder(
      column: $table.bodyThumbnail,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$MessagesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $MessagesTable> {
  $$MessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get conversationId => $composableBuilder(
      column: $table.conversationId, builder: (column) => column);

  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get senderType => $composableBuilder(
      column: $table.senderType, builder: (column) => column);

  GeneratedColumn<String> get senderUid =>
      $composableBuilder(column: $table.senderUid, builder: (column) => column);

  GeneratedColumn<String> get agentId =>
      $composableBuilder(column: $table.agentId, builder: (column) => column);

  GeneratedColumn<String> get bodyType =>
      $composableBuilder(column: $table.bodyType, builder: (column) => column);

  GeneratedColumn<String> get bodyContent => $composableBuilder(
      column: $table.bodyContent, builder: (column) => column);

  GeneratedColumn<String> get bodyUrl =>
      $composableBuilder(column: $table.bodyUrl, builder: (column) => column);

  GeneratedColumn<String> get bodyThumbnail => $composableBuilder(
      column: $table.bodyThumbnail, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MessagesTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $MessagesTable,
    Message,
    $$MessagesTableFilterComposer,
    $$MessagesTableOrderingComposer,
    $$MessagesTableAnnotationComposer,
    $$MessagesTableCreateCompanionBuilder,
    $$MessagesTableUpdateCompanionBuilder,
    (Message, BaseReferences<_$LocalDatabase, $MessagesTable, Message>),
    Message,
    PrefetchHooks Function()> {
  $$MessagesTableTableManager(_$LocalDatabase db, $MessagesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> conversationId = const Value.absent(),
            Value<int> seq = const Value.absent(),
            Value<String> senderType = const Value.absent(),
            Value<String?> senderUid = const Value.absent(),
            Value<String?> agentId = const Value.absent(),
            Value<String> bodyType = const Value.absent(),
            Value<String?> bodyContent = const Value.absent(),
            Value<String?> bodyUrl = const Value.absent(),
            Value<String?> bodyThumbnail = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MessagesCompanion(
            id: id,
            conversationId: conversationId,
            seq: seq,
            senderType: senderType,
            senderUid: senderUid,
            agentId: agentId,
            bodyType: bodyType,
            bodyContent: bodyContent,
            bodyUrl: bodyUrl,
            bodyThumbnail: bodyThumbnail,
            createdAt: createdAt,
            status: status,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String conversationId,
            required int seq,
            required String senderType,
            Value<String?> senderUid = const Value.absent(),
            Value<String?> agentId = const Value.absent(),
            required String bodyType,
            Value<String?> bodyContent = const Value.absent(),
            Value<String?> bodyUrl = const Value.absent(),
            Value<String?> bodyThumbnail = const Value.absent(),
            required DateTime createdAt,
            required String status,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              MessagesCompanion.insert(
            id: id,
            conversationId: conversationId,
            seq: seq,
            senderType: senderType,
            senderUid: senderUid,
            agentId: agentId,
            bodyType: bodyType,
            bodyContent: bodyContent,
            bodyUrl: bodyUrl,
            bodyThumbnail: bodyThumbnail,
            createdAt: createdAt,
            status: status,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MessagesTableProcessedTableManager = ProcessedTableManager<
    _$LocalDatabase,
    $MessagesTable,
    Message,
    $$MessagesTableFilterComposer,
    $$MessagesTableOrderingComposer,
    $$MessagesTableAnnotationComposer,
    $$MessagesTableCreateCompanionBuilder,
    $$MessagesTableUpdateCompanionBuilder,
    (Message, BaseReferences<_$LocalDatabase, $MessagesTable, Message>),
    Message,
    PrefetchHooks Function()>;
typedef $$ConversationLastMessagesTableCreateCompanionBuilder
    = ConversationLastMessagesCompanion Function({
  required String conversationId,
  required String lastMessageId,
  required int lastSeq,
  Value<String?> lastMessage,
  required DateTime lastMessageTime,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$ConversationLastMessagesTableUpdateCompanionBuilder
    = ConversationLastMessagesCompanion Function({
  Value<String> conversationId,
  Value<String> lastMessageId,
  Value<int> lastSeq,
  Value<String?> lastMessage,
  Value<DateTime> lastMessageTime,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$ConversationLastMessagesTableFilterComposer
    extends Composer<_$LocalDatabase, $ConversationLastMessagesTable> {
  $$ConversationLastMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get conversationId => $composableBuilder(
      column: $table.conversationId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastMessageId => $composableBuilder(
      column: $table.lastMessageId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastSeq => $composableBuilder(
      column: $table.lastSeq, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastMessage => $composableBuilder(
      column: $table.lastMessage, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastMessageTime => $composableBuilder(
      column: $table.lastMessageTime,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ConversationLastMessagesTableOrderingComposer
    extends Composer<_$LocalDatabase, $ConversationLastMessagesTable> {
  $$ConversationLastMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get conversationId => $composableBuilder(
      column: $table.conversationId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastMessageId => $composableBuilder(
      column: $table.lastMessageId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastSeq => $composableBuilder(
      column: $table.lastSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastMessage => $composableBuilder(
      column: $table.lastMessage, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastMessageTime => $composableBuilder(
      column: $table.lastMessageTime,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ConversationLastMessagesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $ConversationLastMessagesTable> {
  $$ConversationLastMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get conversationId => $composableBuilder(
      column: $table.conversationId, builder: (column) => column);

  GeneratedColumn<String> get lastMessageId => $composableBuilder(
      column: $table.lastMessageId, builder: (column) => column);

  GeneratedColumn<int> get lastSeq =>
      $composableBuilder(column: $table.lastSeq, builder: (column) => column);

  GeneratedColumn<String> get lastMessage => $composableBuilder(
      column: $table.lastMessage, builder: (column) => column);

  GeneratedColumn<DateTime> get lastMessageTime => $composableBuilder(
      column: $table.lastMessageTime, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ConversationLastMessagesTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $ConversationLastMessagesTable,
    ConversationLastMessage,
    $$ConversationLastMessagesTableFilterComposer,
    $$ConversationLastMessagesTableOrderingComposer,
    $$ConversationLastMessagesTableAnnotationComposer,
    $$ConversationLastMessagesTableCreateCompanionBuilder,
    $$ConversationLastMessagesTableUpdateCompanionBuilder,
    (
      ConversationLastMessage,
      BaseReferences<_$LocalDatabase, $ConversationLastMessagesTable,
          ConversationLastMessage>
    ),
    ConversationLastMessage,
    PrefetchHooks Function()> {
  $$ConversationLastMessagesTableTableManager(
      _$LocalDatabase db, $ConversationLastMessagesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationLastMessagesTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationLastMessagesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConversationLastMessagesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> conversationId = const Value.absent(),
            Value<String> lastMessageId = const Value.absent(),
            Value<int> lastSeq = const Value.absent(),
            Value<String?> lastMessage = const Value.absent(),
            Value<DateTime> lastMessageTime = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ConversationLastMessagesCompanion(
            conversationId: conversationId,
            lastMessageId: lastMessageId,
            lastSeq: lastSeq,
            lastMessage: lastMessage,
            lastMessageTime: lastMessageTime,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String conversationId,
            required String lastMessageId,
            required int lastSeq,
            Value<String?> lastMessage = const Value.absent(),
            required DateTime lastMessageTime,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              ConversationLastMessagesCompanion.insert(
            conversationId: conversationId,
            lastMessageId: lastMessageId,
            lastSeq: lastSeq,
            lastMessage: lastMessage,
            lastMessageTime: lastMessageTime,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ConversationLastMessagesTableProcessedTableManager
    = ProcessedTableManager<
        _$LocalDatabase,
        $ConversationLastMessagesTable,
        ConversationLastMessage,
        $$ConversationLastMessagesTableFilterComposer,
        $$ConversationLastMessagesTableOrderingComposer,
        $$ConversationLastMessagesTableAnnotationComposer,
        $$ConversationLastMessagesTableCreateCompanionBuilder,
        $$ConversationLastMessagesTableUpdateCompanionBuilder,
        (
          ConversationLastMessage,
          BaseReferences<_$LocalDatabase, $ConversationLastMessagesTable,
              ConversationLastMessage>
        ),
        ConversationLastMessage,
        PrefetchHooks Function()>;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$MessagesTableTableManager get messages =>
      $$MessagesTableTableManager(_db, _db.messages);
  $$ConversationLastMessagesTableTableManager get conversationLastMessages =>
      $$ConversationLastMessagesTableTableManager(
          _db, _db.conversationLastMessages);
}
