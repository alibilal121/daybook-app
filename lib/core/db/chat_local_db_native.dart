/// Native (iOS / Android) local DB using sqflite.
/// Fully offline-capable — reads go here first, network syncs into it.
library;

import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/chat.dart';

// The old shared 'daybook_chat.db' is intentionally preserved as an
// unassigned legacy archive. Its owner cannot be proven after switching
// accounts; never automatically attach it to the next login.
const _dbPrefix = 'daybook_chat_user_';
const _dbVersion = 1;

class ChatLocalDb {
  ChatLocalDb._(this._db);
  final Database _db;

  static Future<ChatLocalDb> open({required int userId}) async {
    if (userId <= 0) throw ArgumentError.value(userId, 'userId');
    final dir = await getDatabasesPath();
    final path = p.join(dir, '$_dbPrefix$userId.db');
    final db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return ChatLocalDb._(db);
  }

  /// Version-gated migrations for existing installs — see the identical
  /// note in `offline_local_db_native.dart`. Nothing to migrate yet (still
  /// v1).
  static Future<void> _onUpgrade(
      Database db, int oldVersion, int newVersion) async {
    // if (oldVersion < 2) {
    //   await db.execute('ALTER TABLE ... ADD COLUMN ...');
    // }
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE conversations (
        id INTEGER PRIMARY KEY,
        type TEXT NOT NULL,
        title TEXT,
        avatar TEXT,
        last_message_at TEXT,
        last_message_preview TEXT,
        unread_count INTEGER NOT NULL DEFAULT 0,
        muted INTEGER NOT NULL DEFAULT 0,
        my_role TEXT,
        participants_json TEXT,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE messages (
        id INTEGER PRIMARY KEY,
        local_id TEXT UNIQUE,
        conversation_id INTEGER NOT NULL,
        sender_id INTEGER NOT NULL,
        sender_username TEXT NOT NULL,
        body TEXT NOT NULL DEFAULT '',
        attachment_url TEXT,
        attachment_type TEXT,
        metadata_json TEXT,
        reply_to_id INTEGER,
        reply_to_json TEXT,
        reactions_json TEXT,
        read_by_json TEXT,
        created_at TEXT NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0,
        is_me INTEGER NOT NULL DEFAULT 0,
        pinned_at TEXT,
        starred_at TEXT,
        status TEXT NOT NULL DEFAULT 'sent'
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_messages_conv_created ON messages (conversation_id, created_at)',
    );
    await db.execute(
      'CREATE INDEX idx_messages_status ON messages (status)',
    );
    await db.execute('''
      CREATE TABLE sync_state (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() => _db.close();

  // ── Conversations ────────────────────────────────
  Future<void> upsertConversation(Conversation c) async {
    await _db.insert(
      'conversations',
      _convToRow(c),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertConversations(List<Conversation> list) async {
    final batch = _db.batch();
    for (final c in list) {
      batch.insert(
        'conversations',
        _convToRow(c),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Conversation>> getConversations() async {
    final rows = await _db.query(
      'conversations',
      orderBy: 'last_message_at DESC',
    );
    return rows.map(_rowToConv).toList();
  }

  Future<Conversation?> getConversation(int id) async {
    final rows = await _db.query(
      'conversations',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _rowToConv(rows.first);
  }

  Future<void> deleteConversation(int id) async {
    await _db.delete('conversations', where: 'id = ?', whereArgs: [id]);
    await _db.delete('messages', where: 'conversation_id = ?', whereArgs: [id]);
  }

  // ── Messages ─────────────────────────────────────
  Future<void> upsertMessage(ChatMessage m) async {
    await _db.insert(
      'messages',
      _msgToRow(m),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertMessages(List<ChatMessage> list) async {
    final batch = _db.batch();
    for (final m in list) {
      batch.insert(
        'messages',
        _msgToRow(m),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<ChatMessage>> getMessages(int convId, {int limit = 200}) async {
    final rows = await _db.query(
      'messages',
      where: 'conversation_id = ?',
      whereArgs: [convId],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(_rowToMsg).toList();
  }

  Future<ChatMessage?> getMessage(int id) async {
    final rows = await _db.query(
      'messages',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _rowToMsg(rows.first);
  }

  Future<void> markMessageDeleted(int id) async {
    await _db.update(
      'messages',
      {'deleted': 1, 'body': ''},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── Pending queue ────────────────────────────────
  Future<void> queuePending(ChatMessage msg) async {
    await _db.insert(
      'messages',
      _msgToRow(msg),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ChatMessage>> getPending() async {
    final rows = await _db.query(
      'messages',
      where: "status IN ('pending','failed')",
      orderBy: 'created_at ASC',
    );
    return rows.map(_rowToMsg).toList();
  }

  Future<void> removePending(String localId) async {
    await _db.delete('messages', where: 'local_id = ?', whereArgs: [localId]);
  }

  Future<void> markPendingFailed(String localId) async {
    await _db.update(
      'messages',
      {'status': 'failed'},
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> bumpPendingRetry(String localId) async {
    // no-op — retry count tracked elsewhere if needed
  }

  // ── Sync metadata ────────────────────────────────
  Future<DateTime?> _getSync(String key) async {
    final rows = await _db.query(
      'sync_state',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DateTime.tryParse(rows.first['value'] as String);
  }

  Future<void> _setSync(String key, DateTime dt) async {
    await _db.insert(
      'sync_state',
      {'key': key, 'value': dt.toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DateTime?> getConversationsSyncedAt() => _getSync('conversations');
  Future<void> setConversationsSyncedAt(DateTime dt) =>
      _setSync('conversations', dt);
  Future<DateTime?> getMessagesSyncedAt(int convId) =>
      _getSync('messages_$convId');
  Future<void> setMessagesSyncedAt(int convId, DateTime dt) =>
      _setSync('messages_$convId', dt);

  // ── Maintenance ──────────────────────────────────
  Future<void> clearAll() async {
    await _db.delete('conversations');
    await _db.delete('messages');
    await _db.delete('sync_state');
  }

  Future<int> countMessages(int convId) async {
    final r = await _db.rawQuery(
      'SELECT COUNT(*) as c FROM messages WHERE conversation_id = ?',
      [convId],
    );
    return (r.first['c'] as int?) ?? 0;
  }

  // ── Row converters ───────────────────────────────
  Map<String, dynamic> _convToRow(Conversation c) => {
        'id': c.id,
        'type': c.type,
        'title': c.title,
        'avatar': c.avatar,
        'last_message_at': c.lastMessageAt?.toIso8601String(),
        'last_message_preview': c.lastMessagePreview,
        'unread_count': c.unreadCount,
        'muted': c.muted ? 1 : 0,
        'my_role': c.myRole,
        'participants_json': jsonEncode(c.participants
            .map((p) => {
                  'id': p.id,
                  'username': p.username,
                  'avatar': p.avatar,
                  'role': p.role,
                  'isMe': p.isMe,
                  'lastSeen': p.lastSeen?.toIso8601String(),
                })
            .toList()),
        'synced_at': DateTime.now().toIso8601String(),
      };

  Conversation _rowToConv(Map<String, dynamic> r) {
    List<ChatParticipant> parts = [];
    try {
      final raw = r['participants_json'] as String?;
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List;
        parts = list
            .map((j) =>
                ChatParticipant.fromJson(Map<String, dynamic>.from(j as Map)))
            .toList();
      }
    } catch (_) {}
    return Conversation(
      id: r['id'] as int,
      type: r['type'] as String,
      title: r['title'] as String?,
      avatar: r['avatar'] as String?,
      lastMessageAt: r['last_message_at'] != null
          ? DateTime.tryParse(r['last_message_at'] as String)
          : null,
      lastMessagePreview: r['last_message_preview'] as String?,
      unreadCount: r['unread_count'] as int? ?? 0,
      muted: (r['muted'] as int?) == 1,
      myRole: r['my_role'] as String?,
      participants: parts,
    );
  }

  Map<String, dynamic> _msgToRow(ChatMessage m) => {
        'id': m.id,
        'local_id': m.localId,
        'conversation_id': m.conversationId,
        'sender_id': m.senderId,
        'sender_username': m.senderUsername,
        'body': m.body,
        'attachment_url': m.attachmentUrl,
        'attachment_type': m.attachmentType,
        'metadata_json': m.metadata != null ? jsonEncode(m.metadata) : null,
        'reply_to_id': m.replyToId,
        'reply_to_json': m.replyTo != null
            ? jsonEncode({
                'id': m.replyTo!.id,
                'senderUsername': m.replyTo!.senderUsername,
                'body': m.replyTo!.body,
                'deleted': m.replyTo!.deleted,
                'attachmentType': m.replyTo!.attachmentType,
              })
            : null,
        'reactions_json': jsonEncode(m.reactions),
        'read_by_json': jsonEncode(m.readByUserIds),
        'created_at': m.createdAt.toIso8601String(),
        'deleted': m.deleted ? 1 : 0,
        'is_me': m.isMe ? 1 : 0,
        'pinned_at': m.pinnedAt?.toIso8601String(),
        'starred_at': m.starredAt?.toIso8601String(),
        'status': m.status,
      };

  ChatMessage _rowToMsg(Map<String, dynamic> r) {
    final Map<String, List<int>> reactions = {};
    try {
      final raw = r['reactions_json'] as String?;
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map;
        map.forEach((k, v) {
          if (v is List) {
            reactions[k.toString()] = v
                .map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
                .toList();
          }
        });
      }
    } catch (_) {}

    List<int> readBy = [];
    try {
      final raw = r['read_by_json'] as String?;
      if (raw != null && raw.isNotEmpty) {
        readBy = (jsonDecode(raw) as List)
            .map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
            .toList();
      }
    } catch (_) {}

    ChatMessage? replyTo;
    try {
      final raw = r['reply_to_json'] as String?;
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map;
        replyTo = ChatMessage(
          id: map['id'] as int? ?? 0,
          conversationId: r['conversation_id'] as int,
          senderId: 0,
          senderUsername: (map['senderUsername'] ?? '').toString(),
          body: (map['body'] ?? '').toString(),
          deleted: map['deleted'] == true,
          attachmentType: map['attachmentType'] as String?,
          createdAt: DateTime.now(),
        );
      }
    } catch (_) {}

    return ChatMessage(
      id: r['id'] as int,
      conversationId: r['conversation_id'] as int,
      senderId: r['sender_id'] as int,
      senderUsername: r['sender_username'] as String,
      body: r['body'] as String? ?? '',
      attachmentUrl: r['attachment_url'] as String?,
      attachmentType: r['attachment_type'] as String?,
      metadata: r['metadata_json'] != null
          ? Map<String, dynamic>.from(
              jsonDecode(r['metadata_json'] as String) as Map)
          : null,
      replyToId: r['reply_to_id'] as int?,
      replyTo: replyTo,
      reactions: reactions,
      readByUserIds: readBy,
      createdAt: DateTime.tryParse(r['created_at'] as String) ?? DateTime.now(),
      deleted: (r['deleted'] as int?) == 1,
      isMe: (r['is_me'] as int?) == 1,
      pinnedAt: r['pinned_at'] != null
          ? DateTime.tryParse(r['pinned_at'] as String)
          : null,
      starredAt: r['starred_at'] != null
          ? DateTime.tryParse(r['starred_at'] as String)
          : null,
      localId: r['local_id'] as String?,
      status: r['status'] as String? ?? 'sent',
    );
  }
}
