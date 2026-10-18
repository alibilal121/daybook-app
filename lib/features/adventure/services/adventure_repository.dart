import '../../../core/db/offline_local_db.dart';
import '../../../core/auth/session_token_store.dart';
import '../../../core/network/connectivity_service.dart';
import '../world/world_api.dart';
import 'adventure_api.dart';

/// Offline-aware façade over [AdventureWorldApi] (the reads the native
/// world screen uses) and [AdventureApi] (avatar/progress/quest writes).
///
/// Reads: live when online, write-through into the `adventure_cache`
/// table, and fall back to the last cached copy when offline or when the
/// live call fails. Writes: attempted live when online; on failure (or
/// while already offline) they're queued in `pending_writes` and an
/// optimistic result is returned immediately so the UI doesn't block on
/// sync. [AdventureSyncRunner] drains that queue once connectivity is
/// back (see `adventure_sync_runner.dart`).
class AdventureRepository {
  AdventureRepository({
    required this.worldApi,
    required this.adventureApi,
    required this.db,
    required this.connectivity,
  });

  final AdventureWorldApi worldApi;
  final AdventureApi adventureApi;
  final OfflineLocalDb db;
  final ConnectivityService connectivity;

  static const _feature = 'adventure';

  // ── Reads ────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> worldTree() => _readMap(
        cacheKey: 'world_tree',
        fetch: worldApi.worldTree,
      );

  Future<List<Map<String, dynamic>>> locations() => _readList(
        cacheKey: 'locations',
        fetch: worldApi.locations,
      );

  Future<Map<String, dynamic>> progress() => _readMap(
        cacheKey: 'progress',
        fetch: worldApi.progress,
      );

  Future<Map<String, dynamic>?> me() async {
    if (connectivity.isOnline) {
      try {
        final data = await worldApi.me();
        if (data != null) await _setCacheSafely('me', data);
        return data;
      } catch (_) {
        return _cachedMapOrNull('me');
      }
    }
    return _cachedMapOrNull('me');
  }

  Future<Map<String, dynamic>> hearts() => _readMap(
        cacheKey: 'hearts',
        fetch: worldApi.hearts,
        fallback: const {'hearts': 0, 'max': 5},
      );

  Future<List<Map<String, dynamic>>> quests() => _readList(
        cacheKey: 'quests',
        fetch: worldApi.quests,
      );

  Future<List<Map<String, dynamic>>> inventory() => _readList(
        cacheKey: 'inventory',
        fetch: worldApi.inventory,
      );

  Future<Map<String, dynamic>> bookTree(String bookId) => _readMap(
        cacheKey: 'book_tree:$bookId',
        fetch: () => worldApi.bookTree(bookId),
      );

  // ── Read helpers ─────────────────────────────────────────────────

  Future<Map<String, dynamic>> _readMap({
    required String cacheKey,
    required Future<Map<String, dynamic>> Function() fetch,
    Map<String, dynamic>? fallback,
  }) async {
    if (connectivity.isOnline) {
      try {
        final data = await fetch();
        // Cache write is best-effort and must never masquerade as a fetch
        // failure — a `setCache` hiccup shouldn't discard a good live
        // response or (worse, for writes) look like the live call itself
        // failed.
        await _setCacheSafely(cacheKey, data);
        return data;
      } catch (_) {
        final cached = await _cachedMapOrNull(cacheKey);
        if (cached != null) return cached;
        if (fallback != null) return fallback;
        rethrow;
      }
    }
    final cached = await _cachedMapOrNull(cacheKey);
    if (cached != null) return cached;
    if (fallback != null) return fallback;
    throw StateError('No cached "$cacheKey" available offline');
  }

  Future<List<Map<String, dynamic>>> _readList({
    required String cacheKey,
    required Future<List<Map<String, dynamic>>> Function() fetch,
  }) async {
    if (connectivity.isOnline) {
      try {
        final data = await fetch();
        await _setCacheSafely(cacheKey, data);
        return data;
      } catch (_) {
        final cached = await _cachedListOrNull(cacheKey);
        if (cached != null) return cached;
        rethrow;
      }
    }
    final cached = await _cachedListOrNull(cacheKey);
    if (cached != null) return cached;
    throw StateError('No cached "$cacheKey" available offline');
  }

  /// Writes to `adventure_cache` swallowing any failure — caching is a
  /// side effect of a read/write that already succeeded live, so it must
  /// never be mistaken for that live call failing.
  Future<void> _setCacheSafely(String cacheKey, dynamic value) async {
    try {
      await db.setCache(cacheKey, value);
    } catch (_) {
      // Best-effort — a stale/missing cache entry is recoverable; losing
      // a just-fetched live response or double-queuing a write is not.
    }
  }

  Future<Map<String, dynamic>?> _cachedMapOrNull(String cacheKey) async {
    final raw = await db.getCache(cacheKey);
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  Future<List<Map<String, dynamic>>?> _cachedListOrNull(
    String cacheKey,
  ) async {
    final raw = await db.getCache(cacheKey);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return null;
  }

  // ── Writes ───────────────────────────────────────────────────────

  /// Select the avatar's base. Coalesced — only the latest pick matters
  /// while offline.
  Future<Map<String, dynamic>> selectAvatar({
    required String baseCode,
    String? baseId,
  }) async {
    final originalToken = SessionTokenStore.instance.token;
    final payload = <String, dynamic>{
      'base_code': baseCode,
      if (baseId != null) 'base_id': baseId,
    };
    if (connectivity.isOnline) {
      try {
        final data = await worldApi.selectAvatar(
          baseCode: baseCode,
          baseId: baseId,
        );
        await _setCacheSafely('me', data);
        return data;
      } catch (_) {
        return _queueAndOptimistic(
          expectedSessionToken: originalToken,
          opType: 'avatar_select',
          payload: payload,
          coalesce: true,
          cacheKey: 'me',
        );
      }
    }
    return _queueAndOptimistic(
      expectedSessionToken: originalToken,
      opType: 'avatar_select',
      payload: payload,
      coalesce: true,
      cacheKey: 'me',
    );
  }

  /// Equip cosmetics onto the avatar. Coalesced — only the latest equip
  /// state matters while offline.
  Future<Map<String, dynamic>> equipAvatar(Map<String, dynamic> body) async {
    final originalToken = SessionTokenStore.instance.token;
    if (connectivity.isOnline) {
      try {
        final data = await adventureApi.equipAvatar(body);
        await _setCacheSafely('me', data);
        return data;
      } catch (_) {
        return _queueAndOptimistic(
          expectedSessionToken: originalToken,
          opType: 'avatar_equip',
          payload: body,
          coalesce: true,
          cacheKey: 'me',
        );
      }
    }
    return _queueAndOptimistic(
      expectedSessionToken: originalToken,
      opType: 'avatar_equip',
      payload: body,
      coalesce: true,
      cacheKey: 'me',
    );
  }

  /// Buy a cosmetic. Not coalesced — every purchase is a distinct event.
  Future<Map<String, dynamic>> buyCosmetic(String cosmeticId) async {
    final originalToken = SessionTokenStore.instance.token;
    final payload = <String, dynamic>{'cosmetic_id': cosmeticId};
    if (connectivity.isOnline) {
      try {
        return await adventureApi.buyCosmetic(cosmeticId);
      } catch (_) {
        return _queueAndOptimistic(
          expectedSessionToken: originalToken,
          opType: 'avatar_buy',
          payload: payload,
          coalesce: false,
          ambiguousOutcome: true,
        );
      }
    }
    return _queueAndOptimistic(
      expectedSessionToken: originalToken,
      opType: 'avatar_buy',
      payload: payload,
      coalesce: false,
    );
  }

  /// Claim a completed quest. Not coalesced — every claim is a distinct
  /// event.
  Future<Map<String, dynamic>> claimQuest(String id) async {
    final originalToken = SessionTokenStore.instance.token;
    final payload = <String, dynamic>{'id': id};
    if (connectivity.isOnline) {
      try {
        return await adventureApi.claimQuest(id);
      } catch (_) {
        return _queueAndOptimistic(
          expectedSessionToken: originalToken,
          opType: 'quest_claim',
          payload: payload,
          coalesce: false,
          ambiguousOutcome: true,
        );
      }
    }
    return _queueAndOptimistic(
      expectedSessionToken: originalToken,
      opType: 'quest_claim',
      payload: payload,
      coalesce: false,
    );
  }

  /// Advance a gate/lesson. Not coalesced — every completion is a
  /// distinct event. Online: replays live and caches the fresh progress.
  /// Offline (or on failure): queues the write and optimistically mutates
  /// the cached `progress` blob so the world screen reflects the step
  /// immediately, without waiting for sync.
  Future<Map<String, dynamic>> advance(String lessonId, double score) async {
    final originalToken = SessionTokenStore.instance.token;
    final payload = <String, dynamic>{'lesson_id': lessonId, 'score': score};
    if (connectivity.isOnline) {
      try {
        final data = await adventureApi.advance(lessonId, score);
        await _setCacheSafely('progress', data);
        return data;
      } catch (_) {
        await db.enqueueWrite(
          feature: _feature,
          opType: 'progress_advance',
          expectedSessionToken: originalToken,
          payload: payload,
          ambiguousOutcome: true,
        );
        return _optimisticAdvance(lessonId,
            expectedSessionToken: originalToken);
      }
    }
    await db.enqueueWrite(
      feature: _feature,
      opType: 'progress_advance',
      expectedSessionToken: originalToken,
      payload: payload,
    );
    return _optimisticAdvance(lessonId, expectedSessionToken: originalToken);
  }

  /// Best-effort local mutation of the cached progress blob: marks
  /// [lessonId] unlocked and makes it the current position. The exact
  /// server-side shape of `/adventure/progress/advance` isn't observable
  /// from the client today (it's only ever called through the gate
  /// webview), so this mirrors the fields `_loadWorld()` actually reads
  /// (`unlocked_location_ids`, `current_location_id`) rather than
  /// asserting a full response shape.
  Future<Map<String, dynamic>> _optimisticAdvance(String lessonId,
      {String? expectedSessionToken}) async {
    if (expectedSessionToken != null &&
        SessionTokenStore.instance.token != expectedSessionToken) {
      throw StateError('Session changed during optimistic adventure update');
    }
    final progress = await _cachedMapOrNull('progress') ?? <String, dynamic>{};
    final unlocked = Set<String>.from(
      (progress['unlocked_location_ids'] as List?)?.cast<String>() ?? const [],
    );
    unlocked.add(lessonId);
    progress['unlocked_location_ids'] = unlocked.toList();
    progress['current_location_id'] = lessonId;
    await db.setCache('progress', progress);
    return progress;
  }

  Future<Map<String, dynamic>> _queueAndOptimistic({
    required String opType,
    required Map<String, dynamic> payload,
    required bool coalesce,
    required String? expectedSessionToken,
    String? cacheKey,
    bool ambiguousOutcome = false,
  }) async {
    await db.enqueueWrite(
      feature: _feature,
      opType: opType,
      payload: payload,
      coalesce: coalesce,
      ambiguousOutcome: ambiguousOutcome,
      expectedSessionToken: expectedSessionToken,
    );
    final result = <String, dynamic>{
      ...payload,
      'offline_pending': true,
      if (ambiguousOutcome &&
          !{'avatar_select', 'avatar_equip'}.contains(opType))
        'needs_reconciliation': true,
    };
    if (cacheKey != null) {
      final cached = await _cachedMapOrNull(cacheKey) ?? <String, dynamic>{};
      cached
        ..addAll(payload)
        ..['offline_pending'] = true;
      await db.setCache(cacheKey, cached);
    }
    return result;
  }
}
