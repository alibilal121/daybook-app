import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../core/api/api_client.dart';
import '../core/config/app_config.dart';
import '../core/auth/session_token_store.dart';
import '../core/db/chat_local_db.dart';
import '../core/network/connectivity_service.dart';
import '../models/chat.dart';

const String _socketBase = 'https://realtime.erydu.com';

/// Socket event payloads carry ids the server round-trips from whatever
/// type the sending client used — a JS number, a double, or (as seen from
/// React, whose route param is always a string) a numeric string. A raw
/// `as int?`/`as num?` cast throws on the string case, and that throw was
/// silently swallowed by the empty `catch (_) {}` around every listener
/// below — which is exactly what broke React→Flutter typing. This accepts
/// any of the three instead of assuming the server always sends a number.
int? _toInt(dynamic v) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

class ChatProvider extends ChangeNotifier with WidgetsBindingObserver {
  ChatProvider(this._api, this._prefs, this._connectivity) {
    _wasOnline = _connectivity.isOnline;
    _connectivity.addListener(_onConnectivityChanged);
    // "Online" should mean the app is actually open and in the foreground
    // (how WhatsApp/Telegram/Messenger all do it), not just "the socket
    // happens to still be connected" — a backgrounded app's socket can
    // stay alive for a while and would otherwise show as online long
    // after the person actually left.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    emitActive(state == AppLifecycleState.resumed);
  }

  final ApiClient _api;

  /// Public accessor so screens can hit chat endpoints directly.
  ApiClient get api => _api;

  /// The chat socket also carries the generic `notifications:*` events
  /// (both ride the same `user:<id>` room — see backend notificationService
  /// .setIo). NotificationProvider has no socket of its own, so whoever
  /// wires up the provider tree (see app.dart) sets this to bridge the two
  /// — otherwise the notification bell only ever updates on a cold start.
  void Function()? onNotification;
  final SharedPreferences _prefs;
  final ConnectivityService _connectivity;
  late bool _wasOnline;

  ChatLocalDb? _db;
  io.Socket? _socket;
  bool _connected = false;
  int? _myUserId;
  int _previewEpoch = 0;

  final List<Conversation> _conversations = [];
  final Map<int, List<ChatMessage>> _messagesByConv = {};
  final Map<int, Set<int>> _typingByConv = {};
  final Set<int> _onlineUserIds = {};

  /// localIds currently mid-send. `_drainPending()` runs both on init and
  /// on every reconnect, and a user can also tap manual retry — without
  /// this guard, two of those firing close together (very plausible right
  /// when connectivity comes back) would both POST the same pending
  /// message, creating a duplicate on the server.
  final Set<String> _sendingLocalIds = {};
  int _unreadCount = 0;

  /// Bumped on every `chat:pin` event for a conversation. `ChatProvider`
  /// doesn't cache pinned-message state itself (that's loaded on demand via
  /// [loadPinned]), so this is just a cheap signal the open thread screen
  /// can compare against to know when to re-fetch.
  final Map<int, int> _pinVersion = {};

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

  List<ChatMessage> messagesFor(int convId) {
    final messages = _messagesByConv[convId] ?? const <ChatMessage>[];
    final byId = {for (final message in messages) message.id: message};
    return [for (final message in messages) _resolveReply(message, byId)];
  }

  ChatMessage _resolveReply(ChatMessage message, Map<int, ChatMessage> byId,
      {ChatMessage? previous}) {
    final previousQuote = previous?.replyTo ?? byId[message.id]?.replyTo;
    final target = byId[message.replyToId] ??
        (previousQuote?.id == message.replyToId ? previousQuote : null);
    if (target == null ||
        target.id == message.id ||
        target.conversationId != message.conversationId) {
      return message;
    }
    return message.copyWith(replyTo: target);
  }

  /// Fetch a peek without opening a thread or changing its unread state.
  /// Account changes invalidate both cached and in-flight preview results.
  Future<List<ChatMessage>> previewMessages(int convId) async {
    final owner = _myUserId;
    final epoch = _previewEpoch;
    final db = _db;
    bool current() =>
        owner != null &&
        owner == _myUserId &&
        epoch == _previewEpoch &&
        identical(db, _db);
    if (!current() || conversationById(convId) == null) return const [];
    final cached = List<ChatMessage>.of(messagesFor(convId));
    if (cached.isNotEmpty) return cached;
    try {
      final local = await db?.getMessages(convId, limit: 8) ?? <ChatMessage>[];
      if (!current()) return const [];
      if (local.isNotEmpty) return local;
      final res = await _api.get('/chat/conversations/$convId/messages',
          queryParams: {'limit': 8});
      if (!current()) return const [];
      return (res.data as List)
          .map((j) =>
              ChatMessage.fromJson(j as Map<String, dynamic>, myUserId: owner))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Set<int> typingFor(int convId) => _typingByConv[convId] ?? const {};

  /// User ids the server has told us are currently online (via
  /// `chat:presence` socket events). Only reflects users we share a
  /// conversation with — the server only broadcasts presence for those.
  bool isUserOnline(int userId) => _onlineUserIds.contains(userId);

  /// See [_pinVersion].
  int pinVersion(int convId) => _pinVersion[convId] ?? 0;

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

    // 1. Resolve the owner *before* opening any disk cache. A global chat
    // database can otherwise expose conversations across account switches.
    try {
      final raw = _prefs.getString(AppConfig.userKey);
      if (_myUserId == null && raw != null && raw.isNotEmpty) {
        final match = RegExp(r'"id"\s*:\s*(\d+)').firstMatch(raw);
        if (match != null) _myUserId = int.tryParse(match.group(1) ?? '');
      }
    } catch (_) {}
    final owner = _myUserId;
    if (owner == null ||
        owner <= 0 ||
        SessionTokenStore.instance.token == null) {
      _initialized = false;
      return;
    }

    // 2. Each account gets a separate SQLite file. The historic unowned
    // database is left intact but is never automatically reopened.
    try {
      _db = await ChatLocalDb.open(userId: owner);
    } catch (e) {
      debugPrint('chat DB open failed: $e');
    }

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

  /// Tie the chat to the signed-in account. `init()` reads "who am I" only
  /// once, so after logging out and into another account (or switching
  /// between your own accounts) the provider kept the OLD id: every message
  /// from the current account then looked like it came from someone else, the
  /// old account's conversations stayed on screen, and the live socket stayed
  /// signed in as the old user. When the id changes, drop all of that and
  /// start again for the new account.
  Future<void> bindUser(int userId) async {
    if (_myUserId != null && _myUserId != userId) {
      _socketLog('account changed $_myUserId -> $userId: resetting chat');
      // Disconnect and close the previous user's cache, without deleting
      // their unsent messages. The new account opens its own database.
      await endSession();
      _myUserId = userId;
      await init();
      return;
    }
    _myUserId = userId;
    await init();
  }

  void _recalcUnread() {
    var total = 0;
    for (final c in _conversations) {
      if (!c.muted) total += c.unreadCount;
    }
    _unreadCount = total;
  }

  // ── Socket ───────────────────────────────────────
  /// Timestamped so lines can be lined up against server access logs, which
  /// is how the last round of debugging actually found the real bug.
  void _socketLog(String msg) {
    final t = DateTime.now().toIso8601String().substring(11, 23);
    debugPrint('SOCKET[$t]: $msg');
  }

  int _reconnectAttempt = 0;

  void _connectSocket() {
    _socketLog('_connectSocket CALLED');
    if (_socket != null) {
      _socketLog('already exists, skip (connected=$_connected)');
      return;
    }
    // Check the token exists before connecting — but DON'T capture it into
    // a local. On reconnect, socket_io_client calls the auth function again,
    // so passing setAuthFn means every attempt re-reads the current token
    // from prefs. That survives JWT rotation, the case where the old token
    // expired overnight and the client would otherwise keep resending the
    // dead one forever.
    final initialToken = SessionTokenStore.instance.token;
    _socketLog(
        'token present = ${initialToken != null && initialToken.isNotEmpty}'
        '${initialToken != null && initialToken.length >= 10 ? ' (${initialToken.substring(0, 10)}...)' : ''}');
    if (initialToken == null || initialToken.isEmpty) return;

    const path = '/api/chat/socket';
    const transports = ['websocket', 'polling'];
    _socketLog('connecting to $_socketBase path=$path transports=$transports');

    _socket = io.io(
      _socketBase,
      io.OptionBuilder()
          .setPath(path)
          .setTransports(transports)
          .setAuthFn((cb) => cb({'token': SessionTokenStore.instance.token}))
          .enableReconnection()
          .setReconnectionAttempts(20)
          .setReconnectionDelay(1500)
          .build(),
    );

    // socket_io_client 3.x dropped the separate `connecting`/`reconnecting`/
    // `connect_timeout` events (and their onX convenience methods) — a
    // handshake timeout now just surfaces through `connect_error` below.
    _socket!.onConnect((_) async {
      final transport = _socket?.io.engine?.transport?.name;
      _socketLog('CONNECTED id=${_socket!.id} transport=$transport');
      _reconnectAttempt = 0;
      _connected = true;
      notifyListeners();
      // A (re)connect can happen while backgrounded (e.g. the network
      // dropped and came back while the app was still in the background)
      // — tell the server the real current state instead of letting it
      // assume "active" by default.
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      emitActive(lifecycle == null || lifecycle == AppLifecycleState.resumed);
      await _drainPending();
      unawaited(loadConversations());
    });

    _socket!.onDisconnect((reason) {
      _socketLog('DISCONNECTED reason=$reason');
      _connected = false;
      notifyListeners();
    });

    // `connect_error` fires per attempt (including the very first one) and
    // is where a handshake timeout / TLS / transport failure shows up.
    _socket!.onConnectError((err) {
      _socketLog('CONNECT_ERROR (attempt #$_reconnectAttempt) = $err '
          '[${err?.runtimeType}]');
      _connected = false;
      notifyListeners();
    });

    _socket!.onError((err) {
      _socketLog('ERROR = $err [${err?.runtimeType}]');
    });

    // ── Reconnection lifecycle (manager-level events) ──
    _socket!.onReconnectAttempt((attempt) {
      _reconnectAttempt = attempt is int ? attempt : _reconnectAttempt + 1;
      _socketLog('RECONNECT_ATTEMPT #$_reconnectAttempt');
    });

    _socket!.onReconnect((attempt) {
      _socketLog('RECONNECTED after attempt #$attempt');
    });

    _socket!.onReconnectError((err) {
      _socketLog('RECONNECT_ERROR (attempt #$_reconnectAttempt) = $err '
          '[${err?.runtimeType}]');
    });

    _socket!.onReconnectFailed((_) {
      _socketLog(
          'RECONNECT_FAILED — giving up after $_reconnectAttempt attempts. '
          'Call ChatProvider.reconnectSocket() to retry manually.');
    });

    _socket!.on('chat:message', (data) async {
      debugPrint('SOCKET: chat:message received = $data');
      try {
        final msg = ChatMessage.fromJson(Map<String, dynamic>.from(data as Map),
            myUserId: _myUserId);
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

    // General notifications (achievements, social, admin, etc. — not
    // chat, which was deliberately taken out of this feed). See
    // [onNotification] for why this lives here instead of on
    // NotificationProvider directly.
    _socket!.on('notifications:new', (_) => onNotification?.call());
    _socket!.on('notifications:changed', (_) => onNotification?.call());

    _socket!.on('chat:presence', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final userId = _toInt(map['userId']);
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

    // Sent once, right after this socket connects: who's already online.
    // `chat:presence` broadcasts only reach sockets that were already
    // connected at the moment they fired, so without this a freshly
    // connected/reconnected socket (app restart, token refresh, network
    // drop) starts with an empty online set and wrongly shows everyone
    // offline until their connection state happens to change again.
    _socket!.on('chat:presence:sync', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final ids = (map['onlineUserIds'] as List?)
                ?.map(_toInt)
                .whereType<int>()
                .toSet() ??
            const <int>{};
        _onlineUserIds
          ..clear()
          ..addAll(ids);
        notifyListeners();
      } catch (_) {}
    });

    _socket!.on('chat:typing', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final convId = _toInt(map['conversationId']);
        final userId = _toInt(map['userId']);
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
        final convId = _toInt(map['conversationId']);
        final userId = _toInt(map['userId']);
        final messageId = _toInt(map['messageId']);
        if (convId == null || userId == null || messageId == null) return;
        final list = _messagesByConv[convId];
        if (list == null) return;
        // The server marks every message up to `messageId` as read for this
        // user in one shot (`id <= ? AND sender_id != ?`), not just the one
        // message — matching that here instead of an exact-id match is
        // what makes the blue double-check catch up on all of them, not
        // just the newest one.
        for (var i = 0; i < list.length; i++) {
          if (list[i].id <= messageId &&
              list[i].senderId != userId &&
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
        final messageId = _toInt(map['messageId']);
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

    // Pin/unpin a message. Payload: {messageId, conversationId, pinned}.
    // No pinned-message cache lives here (see [loadPinned]) — just bump a
    // version counter the open thread screen polls against to know when
    // to re-fetch its pinned strip.
    _socket!.on('chat:pin', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final convId = _toInt(map['conversationId']);
        if (convId == null) return;
        _pinVersion[convId] = (_pinVersion[convId] ?? 0) + 1;
        notifyListeners();
      } catch (_) {}
    });

    // Someone added me to a group. Payload: {conversationId}. Simplest safe
    // handling is a full resync so the new conversation (with its full
    // participant list, title, etc.) appears in the list.
    _socket!.on('chat:conversation-added', (_) {
      unawaited(loadConversations());
    });

    // Conversation metadata changed — rename, avatar, membership, role.
    // Payload shape varies by which of those it was; rather than branch on
    // it, just resync from REST like chat:notification already does.
    _socket!.on('chat:conversation-updated', (_) {
      unawaited(loadConversations());
    });

    // A conversation was deleted (group deleted for everyone, or a direct
    // chat hidden for just me). Payload: {conversationId}.
    _socket!.on('chat:conversation-deleted', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final convId = _toInt(map['conversationId']);
        if (convId == null) return;
        _conversations.removeWhere((c) => c.id == convId);
        _messagesByConv.remove(convId);
        _recalcUnread();
        notifyListeners();
      } catch (_) {}
    });
  }

  /// Number of reconnect attempts made since the last successful connect —
  /// exposed so a debug UI can show it without reading logs.
  int get reconnectAttempt => _reconnectAttempt;

  /// Tears down the current socket (if any) and opens a fresh one. Safe to
  /// call after `RECONNECT_FAILED` (the automatic retry loop gives up after
  /// 20 attempts) or any time a manual "retry connection" affordance is
  /// wanted, e.g. from a debug screen or a "can't connect" banner.
  void reconnectSocket() {
    _socketLog('reconnectSocket() — tearing down and reconnecting');
    _socket?.dispose();
    _socket = null;
    _connected = false;
    _reconnectAttempt = 0;
    notifyListeners();
    _connectSocket();
  }

  /// Disconnect on logout/401 and hide all in-memory user state.
  /// Keep the last owner ID so [bindUser] can erase stale local chat data
  /// before any different account is allowed to hydrate it.
  Future<void> endSession() async {
    _previewEpoch++;
    _socket?.dispose();
    _socket = null;
    _connected = false;
    _initialized = false;
    _conversations.clear();
    _messagesByConv.clear();
    _typingByConv.clear();
    _onlineUserIds.clear();
    _sendingLocalIds.clear();
    _pinVersion.clear();
    _unreadCount = 0;
    _loadingList = false;
    _loadingThread = false;
    final previous = _db;
    _db = null;
    notifyListeners();
    await previous?.close();
  }

  @override
  void dispose() {
    _previewEpoch++;
    WidgetsBinding.instance.removeObserver(this);
    _connectivity.removeListener(_onConnectivityChanged);
    _socket?.dispose();
    _db?.close();
    super.dispose();
  }

  /// Tells the server whether the app is currently in the foreground.
  /// The socket itself stays connected either way (so messages/push still
  /// arrive in the background) — only the presence signal changes.
  void emitActive(bool active) {
    _socket?.emit('chat:active', {'active': active});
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
          .map((j) => ChatMessage.fromJson(j as Map<String, dynamic>,
              myUserId: _myUserId))
          .toList();

      // Merge pending sends that aren't in the server list yet
      final pending = (await db?.getPending() ?? [])
          .where((m) => m.conversationId == convId)
          .toList();

      final previous = {for (final m in messagesFor(convId)) m.id: m};
      final byId = {...previous, for (final m in list) m.id: m};
      final merged = <ChatMessage>[
        for (final m in list) _resolveReply(m, byId, previous: previous[m.id]),
        ...pending,
      ];
      _messagesByConv[convId] = merged;
      await db?.upsertMessages(
          merged.where((m) => !m.isPending && !m.isFailed).toList());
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
    msg = _resolveReply(msg, {
      for (final m in messagesFor(msg.conversationId)) m.id: m,
    });
    final list = _messagesByConv.putIfAbsent(msg.conversationId, () => []);
    final idx = list.indexWhere((m) => m.id == msg.id && msg.id != 0);
    if (idx >= 0) {
      list[idx] = msg;
    } else {
      // Sending goes over REST, but the server also broadcasts the new
      // message to the whole room (including the sender) over the socket —
      // and that broadcast can land before the REST response does. Without
      // this, it doesn't match the optimistic 'pending' row [sendMessage]
      // added (that one carries a temporary negative id, this one the real
      // id) and gets appended as a second copy; [_attemptSend]'s later
      // REST-response reconciliation then has nothing left to replace,
      // since this loop already consumed the pending row. A full reload
      // dedupes by real id, which is why refreshing "fixes" it.
      final pendingIdx = msg.isMe
          ? list.indexWhere((m) => m.status == 'pending' && m.body == msg.body)
          : -1;
      if (pendingIdx >= 0) {
        final localId = list[pendingIdx].localId;
        list[pendingIdx] = msg;
        if (localId != null) await _db?.removePending(localId);
      } else if (!list.any((m) => m.id == msg.id && msg.id != 0)) {
        list.add(msg);
      }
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
      replyTo: {for (final m in messagesFor(convId)) m.id: m}[replyToId],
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
    final localId = pending.localId;
    if (localId != null && !_sendingLocalIds.add(localId)) {
      // Already mid-send for this message (a concurrent drain/retry) —
      // don't fire a second POST for the same content.
      return null;
    }
    try {
      // If socket offline, try REST as fallback
      try {
        final payload = <String, dynamic>{'body': pending.body};
        if (pending.replyToId != null) {
          payload['replyToId'] = pending.replyToId;
        }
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
        var real = ChatMessage.fromJson(res.data as Map<String, dynamic>,
            myUserId: _myUserId);
        real = _resolveReply(real, {
          for (final m in messagesFor(pending.conversationId)) m.id: m,
        });
        if (real.replyTo == null && real.replyToId == pending.replyToId) {
          real = real.copyWith(replyTo: pending.replyTo);
        }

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
    } finally {
      if (localId != null) _sendingLocalIds.remove(localId);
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

  /// [role] must be 'admin' or 'member' — the backend restricts this to
  /// the group owner and never allows promoting anyone to 'owner' through
  /// this endpoint.
  Future<bool> setParticipantRole(int convId, int userId, String role) async {
    try {
      await _api.put(
        '/chat/conversations/$convId/participants/$userId/role',
        data: {'role': role},
      );
      await loadConversations();
      return true;
    } catch (e) {
      debugPrint('setParticipantRole: $e');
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
