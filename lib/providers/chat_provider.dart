import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../core/api/api_client.dart';
import '../core/config/app_config.dart';
import '../core/db/chat_local_db.dart';
import '../core/network/connectivity_service.dart';
import '../models/chat.dart';

const String _socketBase = 'https://realtime.erydu.com';

class ChatProvider extends ChangeNotifier {
  ChatProvider(this._api, this._prefs, this._connectivity) {
    _wasOnline = _connectivity.isOnline;
    _connectivity.addListener(_onConnectivityChanged);
  }

  final ApiClient _api;

  /// Public accessor so screens can hit chat endpoints directly.
  ApiClient get api => _api;
  final SharedPreferences _prefs;
  final ConnectivityService _connectivity;
  late bool _wasOnline;

  ChatLocalDb? _db;
  io.Socket? _socket;
  bool _connected = false;
  int? _myUserId;

  final List<Conversation> _conversations = [];
  final Map<int, List<ChatMessage>> _messagesByConv = {};
  final Map<int, Set<int>> _typingByConv = {};
  final Set<int> _onlineUserIds = {};
  int _unreadCount = 0;

  bool _loadingList = false;
  bool _loadingThread = false;
  bool _initialized = false;
  bool _syncing = false;
  String? _error;

  // ── Getters ──────────────────────────────────────
  bool get connected => _connected;
  List<Conversation> get conversations => List.unmodifiable(_conversations);
  int get unreadCount => _unreadCount;
  bool get loadingList => _loadingList;
  bool get loadingThread => _loadingThread;
  bool get syncing => _syncing;
  String? get error => _error;
  int? get myUserId => _myUserId;

  /// Count of messages across all (currently loaded) conversations that
  /// haven't reached the server yet — queued ('pending') or failed to
  /// send ('failed'). Drives an app-wide offline indicator.
  int get pendingCount {
    var total = 0;
    for (final list in _messagesByConv.values) {
      for (final m in list) {
        if (m.status == 'pending' || m.status == 'failed') total++;
      }
    }
    return total;
  }

  List<ChatMessage> messagesFor(int convId) =>
      _messagesByConv[convId] ?? const [];

  Set<int> typingFor(int convId) => _typingByConv[convId] ?? const {};

  /// User ids the server has told us are currently online (via
  /// `chat:presence` socket events). Only reflects users we share a
  /// conversation with — the server only broadcasts presence for those.
  bool isUserOnline(int userId) => _onlineUserIds.contains(userId);

  Conversation? conversationById(int id) {
    for (final c in _conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  // ── Init ─────────────────────────────────────────
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // 1. Open local DB
    try {
      _db = await ChatLocalDb.open();
    } catch (e) {
      debugPrint('chat DB open failed: $e');
    }

    // 2. Load my user ID
    try {
      final raw = _prefs.getString(AppConfig.userKey);
      if (raw != null && raw.isNotEmpty) {
        final match = RegExp(r'"id"\s*:\s*(\d+)').firstMatch(raw);
        if (match != null) _myUserId = int.tryParse(match.group(1) ?? '');
      }
    } catch (_) {}

    // 3. Hydrate from DB instantly (offline-first)
    await _hydrateFromDb();

    // 4. Connect socket
    _connectSocket();

    // 5. Sync from network in background
    unawaited(loadConversations());
  }

  Future<void> _hydrateFromDb() async {
    final db = _db;
    if (db == null) return;
    try {
      final list = await db.getConversations();
      _conversations
        ..clear()
        ..addAll(list);
      // Preload messages for the top conversations
      for (final c in list.take(20)) {
        final msgs = await db.getMessages(c.id, limit: 100);
        if (msgs.isNotEmpty) _messagesByConv[c.id] = msgs;
      }
      _recalcUnread();
      notifyListeners();
    } catch (e) {
      debugPrint('hydrate failed: $e');
    }
  }

  void _recalcUnread() {
    var total = 0;
    for (final c in _conversations) {
      if (!c.muted) total += c.unreadCount;
    }
    _unreadCount = total;
  }

  // ── Socket ───────────────────────────────────────
  void _connectSocket() {
    if (_socket != null) return;
    final token = _prefs.getString(AppConfig.tokenKey);
    if (token == null || token.isEmpty) return;

    _socket = io.io(
      _socketBase,
      io.OptionBuilder()
          .setPath('/api/chat/socket')
          .setTransports(['polling', 'websocket'])
          .setAuth({'token': token})
          .enableReconnection()
          .setReconnectionAttempts(20)
          .setReconnectionDelay(1500)
          .build(),
    );

    _socket!.onConnect((_) async {
      _connected = true;
      notifyListeners();
      await _drainPending();
      unawaited(loadConversations());
    });

    _socket!.onDisconnect((_) {
      _connected = false;
      notifyListeners();
    });

    _socket!.onConnectError((_) {
      _connected = false;
      notifyListeners();
    });

    _socket!.on('chat:message', (data) async {
      try {
        final msg =
            ChatMessage.fromJson(Map<String, dynamic>.from(data as Map));
        await _persistMessage(msg);
        await _bumpConversationPreview(msg);
        notifyListeners();
      } catch (e) {
        debugPrint('chat:message error: $e');
      }
    });

    _socket!.on('chat:notification', (_) {
      unawaited(loadConversations());
    });

    _socket!.on('chat:presence', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final userId = map['userId'] as int?;
        final online = map['online'] == true;
        if (userId == null) return;
        if (online) {
          _onlineUserIds.add(userId);
        } else {
          _onlineUserIds.remove(userId);
        }
        notifyListeners();
      } catch (_) {}
    });

    _socket!.on('chat:typing', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final convId = map['conversationId'] as int?;
        final userId = map['userId'] as int?;
        final isTyping = map['isTyping'] == true;
        if (convId == null || userId == null) return;
        final set = _typingByConv.putIfAbsent(convId, () => {});
        if (isTyping) {
          set.add(userId);
        } else {
          set.remove(userId);
        }
        notifyListeners();
      } catch (_) {}
    });

    _socket!.on('chat:read', (data) async {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final convId = map['conversationId'] as int?;
        final userId = map['userId'] as int?;
        final messageId = map['messageId'] as int?;
        if (convId == null || userId == null || messageId == null) return;
        final list = _messagesByConv[convId];
        if (list == null) return;
        for (var i = 0; i < list.length; i++) {
          if (list[i].id == messageId &&
              !list[i].readByUserIds.contains(userId)) {
            final newRead = [...list[i].readByUserIds, userId];
            list[i] = list[i].copyWith(readByUserIds: newRead);
            await _db?.upsertMessage(list[i]);
          }
        }
        notifyListeners();
      } catch (_) {}
    });

    _socket!.on('chat:reaction', (data) async {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final messageId = map['messageId'] as int?;
        if (messageId == null) return;
        final reactions = map['reactions'];
        for (final entry in _messagesByConv.entries) {
          final list = entry.value;
          for (var i = 0; i < list.length; i++) {
            if (list[i].id == messageId) {
              final newReactions = <String, List<int>>{};
              if (reactions is Map) {
                reactions.forEach((k, v) {
                  if (v is List) {
                    newReactions[k.toString()] = v
                        .map((e) =>
                            e is int ? e : int.tryParse(e.toString()) ?? 0)
                        .toList();
                  }
                });
              }
              list[i] = list[i].copyWith(reactions: newReactions);
              await _db?.upsertMessage(list[i]);
            }
          }
        }
        notifyListeners();
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _connectivity.removeListener(_onConnectivityChanged);
    _socket?.dispose();
    _db?.close();
    super.dispose();
  }

  // ── Connectivity ─────────────────────────────────
  /// Fires whenever [ConnectivityService] flips state. We only care about
  /// the offline→online edge: that's when queued sends are worth retrying.
  void _onConnectivityChanged() {
    final isOnline = _connectivity.isOnline;
    if (isOnline && !_wasOnline) {
      unawaited(onConnectivityRestored());
    }
    _wasOnline = isOnline;
  }

  /// Drains the pending-send queue and refreshes the conversation list.
  /// Called automatically when connectivity is regained; also safe to call
  /// directly (e.g. from a manual "retry" affordance).
  Future<void> onConnectivityRestored() async {
    await _drainPending();
    unawaited(loadConversations());
  }

  // ── Conversation sync ────────────────────────────
  Future<void> loadConversations() async {
    if (_syncing) return;
    _syncing = true;
    _loadingList = _conversations.isEmpty;
    notifyListeners();
    try {
      final res = await _api.get('/chat/conversations');
      final list = (res.data as List)
          .map((j) => Conversation.fromJson(j as Map<String, dynamic>))
          .toList();

      // Merge with local unread + pending previews: if the server hasn't
      // caught up yet (e.g. a read receipt race), keep the local unread
      // count instead of flashing it to zero.
      for (var i = 0; i < list.length; i++) {
        final c = list[i];
        final local = conversationById(c.id);
        if (local != null && c.unreadCount == 0 && local.unreadCount > 0) {
          list[i] = c.copyWith(unreadCount: local.unreadCount);
        }
      }

      _conversations
        ..clear()
        ..addAll(list);
      await _db?.upsertConversations(list);
      _recalcUnread();
      await _loadUnreadCount();
    } catch (e) {
      _error = e.toString();
      debugPrint('loadConversations: $e');
      // Live fetch failed (offline / network error) — fall back to
      // whatever is on disk so the list isn't left empty. This is mostly
      // a no-op after init() (hydrateFromDb already populated
      // _conversations), but covers a failed refresh before that happened.
      if (_conversations.isEmpty) {
        final local = await _db?.getConversations();
        if (local != null && local.isNotEmpty) {
          _conversations
            ..clear()
            ..addAll(local);
          _recalcUnread();
        }
      }
    } finally {
      _syncing = false;
      _loadingList = false;
      notifyListeners();
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      final res = await _api.get('/chat/unread-count');
      _unreadCount = (res.data['total'] as int?) ?? _unreadCount;
    } catch (_) {}
  }

  // ── Message sync ─────────────────────────────────
  Future<void> loadMessages(int convId, {int? before, int limit = 50}) async {
    // Instant: read from DB first
    final db = _db;
    if (db != null && _messagesByConv[convId] == null) {
      final cached = await db.getMessages(convId, limit: 200);
      if (cached.isNotEmpty) {
        _messagesByConv[convId] = cached;
        notifyListeners();
      }
    }

    _loadingThread = _messagesByConv[convId] == null;
    notifyListeners();

    try {
      final query = <String, dynamic>{'limit': limit};
      if (before != null) query['before'] = before;
      final res = await _api.get('/chat/conversations/$convId/messages',
          queryParams: query);
      final list = (res.data as List)
          .map((j) => ChatMessage.fromJson(j as Map<String, dynamic>))
          .toList();

      // Merge pending sends that aren't in the server list yet
      final pending = (await db?.getPending() ?? [])
          .where((m) => m.conversationId == convId)
          .toList();

      final merged = <ChatMessage>[...list, ...pending];
      _messagesByConv[convId] = merged;
      await db?.upsertMessages(list);
      await db?.setMessagesSyncedAt(convId, DateTime.now());
    } catch (e) {
      debugPrint('loadMessages: $e');
    } finally {
      _loadingThread = false;
      notifyListeners();
    }
  }

  // ── Persistence helpers ──────────────────────────
  Future<void> _persistMessage(ChatMessage msg) async {
    final list = _messagesByConv.putIfAbsent(msg.conversationId, () => []);
    final idx = list.indexWhere((m) => m.id == msg.id && msg.id != 0);
    if (idx >= 0) {
      list[idx] = msg;
    } else if (!list.any((m) => m.id == msg.id && msg.id != 0)) {
      list.add(msg);
    }
    await _db?.upsertMessage(msg);
  }

  Future<void> _bumpConversationPreview(ChatMessage msg) async {
    final idx = _conversations.indexWhere((c) => c.id == msg.conversationId);
    if (idx < 0) {
      unawaited(loadConversations());
      return;
    }
    final c = _conversations[idx];
    final updated = c.copyWith(
      lastMessageAt: msg.createdAt,
      lastMessagePreview:
          msg.body.isNotEmpty ? msg.body : _previewFor(msg.attachmentType),
      unreadCount: msg.isMe ? c.unreadCount : c.unreadCount + 1,
      lastMessageIsMe: msg.isMe,
      lastMessageId: msg.id,
      // A freshly-arrived message means the row is no longer in the
      // "manually marked unread" state; it's unread for the normal reason.
      markedUnread: msg.isMe ? c.markedUnread : false,
    );
    _conversations[idx] = updated;
    _conversations.sort((a, b) => (b.lastMessageAt ?? DateTime(0))
        .compareTo(a.lastMessageAt ?? DateTime(0)));
    await _db?.upsertConversation(updated);
    _recalcUnread();
  }

  String _previewFor(String? type) {
    switch (type) {
      case 'image':
        return '📷 Photo';
      case 'audio':
        return '🎤 Voice message';
      case 'video':
        return '🎥 Video';
      case 'file':
        return '📎 File';
      case 'result':
        return '🏆 Shared result';
      default:
        return '';
    }
  }

  // ── Send ─────────────────────────────────────────
  String _newLocalId() =>
      'local_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(9999)}';

  Future<ChatMessage?> sendMessage(
    int convId,
    String body, {
    int? replyToId,
    String? attachmentUrl,
    String? attachmentType,
    Map<String, dynamic>? metadata,
  }) async {
    final localId = _newLocalId();
    final myId = _myUserId ?? 0;
    final myName = _readMyUsername();

    final pending = ChatMessage(
      id: -DateTime.now().millisecondsSinceEpoch, // temporary negative ID
      conversationId: convId,
      senderId: myId,
      senderUsername: myName,
      body: body,
      attachmentUrl: attachmentUrl,
      attachmentType: attachmentType,
      metadata: metadata,
      replyToId: replyToId,
      createdAt: DateTime.now(),
      isMe: true,
      localId: localId,
      status: 'pending',
    );

    // 1. Instant optimistic insert
    final list = _messagesByConv.putIfAbsent(convId, () => []);
    list.add(pending);
    await _db?.queuePending(pending);
    await _bumpConversationPreview(pending);
    notifyListeners();

    // 2. Try to send
    return _attemptSend(pending);
  }

  String _readMyUsername() {
    try {
      final raw = _prefs.getString(AppConfig.userKey);
      if (raw == null) return 'You';
      final match = RegExp(r'"username"\s*:\s*"([^"]+)"').firstMatch(raw);
      return match?.group(1) ?? 'You';
    } catch (_) {
      return 'You';
    }
  }

  Future<ChatMessage?> _attemptSend(ChatMessage pending) async {
    // If socket offline, try REST as fallback
    try {
      final payload = <String, dynamic>{'body': pending.body};
      if (pending.replyToId != null) payload['replyToId'] = pending.replyToId;
      if (pending.attachmentUrl != null) {
        payload['attachmentUrl'] = pending.attachmentUrl;
      }
      if (pending.attachmentType != null) {
        payload['attachmentType'] = pending.attachmentType;
      }
      if (pending.metadata != null) payload['metadata'] = pending.metadata;

      final res = await _api.post(
        '/chat/conversations/${pending.conversationId}/messages',
        data: payload,
      );
      final real = ChatMessage.fromJson(res.data as Map<String, dynamic>);

      // Replace the pending entry
      final list = _messagesByConv[pending.conversationId]!;
      final idx = list.indexWhere((m) => m.localId == pending.localId);
      if (idx >= 0) list[idx] = real;
      await _db?.removePending(pending.localId!);
      await _db?.upsertMessage(real);
      await _bumpConversationPreview(real);
      notifyListeners();
      return real;
    } catch (e) {
      debugPrint('send failed, will retry: $e');
      await _db?.markPendingFailed(pending.localId!);
      // Update in-memory status
      final list = _messagesByConv[pending.conversationId];
      if (list != null) {
        final idx = list.indexWhere((m) => m.localId == pending.localId);
        if (idx >= 0) list[idx] = list[idx].copyWith(status: 'failed');
      }
      notifyListeners();
      return null;
    }
  }

  Future<void> _drainPending() async {
    final db = _db;
    if (db == null) return;
    final pending = await db.getPending();
    for (final m in pending) {
      await _attemptSend(m);
    }
  }

  Future<void> retryPending(int convId) async {
    final list = _messagesByConv[convId] ?? [];
    final failed = list.where((m) => m.status == 'failed').toList();
    for (final m in failed) {
      await _attemptSend(m);
    }
  }

  // ── Typing / read / delete / react ───────────────
  void emitTyping(int convId, bool isTyping) {
    _socket?.emit('chat:typing', {
      'conversationId': convId,
      'isTyping': isTyping,
    });
  }

  Future<void> markRead(int convId, int messageId) async {
    try {
      _socket?.emit('chat:read', {
        'conversationId': convId,
        'messageId': messageId,
      });
      await _api.post(
        '/chat/conversations/$convId/read',
        data: {'messageId': messageId},
      );
      final idx = _conversations.indexWhere((c) => c.id == convId);
      if (idx >= 0 &&
          (_conversations[idx].unreadCount > 0 ||
              _conversations[idx].markedUnread)) {
        final c = _conversations[idx];
        _conversations[idx] = c.copyWith(unreadCount: 0, markedUnread: false);
        await _db?.upsertConversation(_conversations[idx]);
        _recalcUnread();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> deleteMessage(int convId, int messageId) async {
    try {
      await _api.delete('/chat/messages/$messageId');
    } catch (e) {
      debugPrint('deleteMessage: $e');
      return;
    }
    // The server only ever deletes messages the caller sent — mirror that
    // locally so a failed/rejected delete of someone else's message never
    // shows as deleted on screen.
    final list = _messagesByConv[convId];
    if (list != null) {
      for (var i = 0; i < list.length; i++) {
        if (list[i].id == messageId && list[i].isMe) {
          list[i] = list[i].copyWith(deleted: true, body: '');
          await _db?.upsertMessage(list[i]);
        }
      }
    }
    notifyListeners();
  }

  bool sendReaction(int messageId, String emoji) {
    try {
      _socket?.emit('chat:reaction', {'messageId': messageId, 'emoji': emoji});
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Conversation actions ─────────────────────────
  Future<Conversation?> createDirect(int otherUserId) async {
    final result = await createDirectWithReason(otherUserId);
    return result.$1;
  }

  /// Like [createDirect] but returns the server's reason when blocked.
  /// (conversation, null) on success; (null, errorMessage) on failure.
  Future<(Conversation?, String?)> createDirectWithReason(
      int otherUserId) async {
    debugPrint('[CDWR-1] called with otherUserId=$otherUserId');
    try {
      debugPrint('[CDWR-2] about to POST /chat/conversations');
      final res = await _api.post('/chat/conversations', data: {
        'type': 'direct',
        'participantIds': [otherUserId],
      });
      debugPrint(
          '[CDWR-3] POST returned: status=${res.statusCode} data=${res.data}');
      final conv = Conversation.fromJson(res.data as Map<String, dynamic>);
      await _db?.upsertConversation(conv);
      await loadConversations();
      return (conv, null);
    } catch (e) {
      debugPrint('[CDWR-ERR] exception: $e');
      debugPrint('[CDWR-ERR] stack: ${StackTrace.current}');
      var msg = e.toString();
      final m = RegExp(r'^ApiException\([0-9]+\):\s*(.+)$').firstMatch(msg);
      if (m != null && m.groupCount >= 1) {
        msg = m.group(1)!.trim();
      }
      return (null, msg);
    }
  }

  Future<Conversation?> createGroup(String title, List<int> memberIds) async {
    try {
      final res = await _api.post('/chat/conversations', data: {
        'type': 'group',
        'title': title,
        'participantIds': memberIds,
      });
      final conv = Conversation.fromJson(res.data as Map<String, dynamic>);
      await _db?.upsertConversation(conv);
      await loadConversations();
      return conv;
    } catch (e) {
      debugPrint('createGroup: $e');
      return null;
    }
  }

  Future<bool> muteConversation(int convId, bool muted,
      {String? duration}) async {
    try {
      await _api.post(
        '/chat/conversations/$convId/mute',
        data: {'muted': muted, 'duration': duration},
      );
      final idx = _conversations.indexWhere((c) => c.id == convId);
      if (idx >= 0) {
        final c = _conversations[idx];
        _conversations[idx] = c.copyWith(muted: muted);
        await _db?.upsertConversation(_conversations[idx]);
        _recalcUnread();
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('muteConversation: $e');
      return false;
    }
  }

  Future<bool> deleteConversation(int convId) async {
    try {
      await _api.delete('/chat/conversations/$convId');
      _conversations.removeWhere((c) => c.id == convId);
      _messagesByConv.remove(convId);
      await _db?.deleteConversation(convId);
      _recalcUnread();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('deleteConversation: $e');
      return false;
    }
  }

  Future<bool> leaveConversation(int convId) async {
    try {
      await _api.post('/chat/conversations/$convId/leave');
      _conversations.removeWhere((c) => c.id == convId);
      _messagesByConv.remove(convId);
      await _db?.deleteConversation(convId);
      _recalcUnread();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('leaveConversation: $e');
      return false;
    }
  }

  Future<bool> renameGroup(int convId, String title, {String? avatar}) async {
    try {
      final payload = <String, dynamic>{'title': title};
      if (avatar != null) payload['avatar'] = avatar;
      await _api.put('/chat/conversations/$convId', data: payload);
      await loadConversations();
      return true;
    } catch (e) {
      debugPrint('renameGroup: $e');
      return false;
    }
  }

  Future<bool> addParticipants(int convId, List<int> userIds) async {
    try {
      await _api.post(
        '/chat/conversations/$convId/add',
        data: {'userIds': userIds},
      );
      await loadConversations();
      return true;
    } catch (e) {
      debugPrint('addParticipants: $e');
      return false;
    }
  }

  Future<bool> removeParticipant(int convId, int userId) async {
    try {
      await _api.delete('/chat/conversations/$convId/participants/$userId');
      await loadConversations();
      return true;
    } catch (e) {
      debugPrint('removeParticipant: $e');
      return false;
    }
  }

  // ── Pin / Star / Search ──────────────────────────
  Future<List<PinnedMessage>> loadPinned(int convId) async {
    try {
      final res = await _api.get('/chat/conversations/$convId/pinned');
      return (res.data as List)
          .map((j) => PinnedMessage.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> pinMessage(int convId, int messageId, bool pinned) async {
    try {
      await _api.post(
        '/chat/messages/$messageId/pin',
        data: {'pinned': pinned, 'conversationId': convId},
      );
      return true;
    } catch (e) {
      debugPrint('pinMessage: $e');
      return false;
    }
  }

  Future<bool> starMessage(int messageId, bool starred) async {
    try {
      await _api.post(
        '/chat/messages/$messageId/star',
        data: {'starred': starred},
      );
      return true;
    } catch (e) {
      debugPrint('starMessage: $e');
      return false;
    }
  }

  Future<List<StarredMessage>> loadStarred() async {
    try {
      final res = await _api.get('/chat/starred');
      return (res.data as List)
          .map((j) => StarredMessage.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<MessageSearchHit>> searchMessages(String query) async {
    if (query.trim().length < 2) return [];
    try {
      final res = await _api.get(
        '/chat/search',
        queryParams: {'q': query.trim(), 'limit': 50},
      );
      return (res.data as List)
          .map((j) => MessageSearchHit.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('searchMessages: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (query.trim().length < 2) return [];
    try {
      final res = await _api.get(
        '/social/search',
        queryParams: {'q': query.trim()},
      );
      return (res.data as List)
          .map((j) => Map<String, dynamic>.from(j as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  //  Conversation actions (pin / favorite / archive / unread / clear)
  // ═══════════════════════════════════════════════════════════════════
  Future<bool> pinConversation(int convId, bool pinned) async {
    try {
      await _api
          .post('/chat/conversations/$convId/pin', data: {'pinned': pinned});
      await loadConversations();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> favoriteConversation(int convId, bool favorite) async {
    try {
      await _api.post('/chat/conversations/$convId/favorite',
          data: {'favorite': favorite});
      await loadConversations();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> archiveConversation(int convId, bool archived) async {
    try {
      await _api.post('/chat/conversations/$convId/archive',
          data: {'archived': archived});
      await loadConversations();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markConversationUnread(int convId) async {
    try {
      await _api.post('/chat/conversations/$convId/unread');
      await loadConversations();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markConversationRead(int convId) async {
    try {
      await _api.post('/chat/conversations/$convId/read');
      await loadConversations();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> clearConversation(int convId) async {
    try {
      await _api.post('/chat/conversations/$convId/clear');
      await loadConversations();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> blockUser(int userId) async {
    try {
      await _api.post('/chat/users/$userId/block');
      await loadConversations();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> unblockUser(int userId) async {
    try {
      await _api.delete('/chat/users/$userId/block');
      await loadConversations();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> blockStatus(int userId) async {
    try {
      final res = await _api.get('/chat/users/$userId/block-status');
      return res.data as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<bool> reportConversation(int convId) async {
    try {
      await _api.post('/chat/conversations/$convId/report');
      return true;
    } catch (_) {
      return false;
    }
  }
}
