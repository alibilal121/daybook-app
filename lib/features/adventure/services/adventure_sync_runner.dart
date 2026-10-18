import 'dart:convert';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/active_account.dart';
import '../../../core/auth/session_token_store.dart';
import '../../../core/db/offline_local_db.dart';
import '../../../core/db/offline_write_policy.dart';
import '../../../core/network/connectivity_service.dart';
import '../world/world_api.dart';
import 'adventure_api.dart';

/// Drains the `adventure` slice of `pending_writes` — the outbound queue
/// [AdventureRepository] fills when a write fails or is made while
/// offline.
///
/// A process-wide singleton (mirrors `RewardsService.instance`, already
/// used elsewhere in this app): [init] is cheap and idempotent, so it can
/// be called from every post-login frame callback in `app.dart` without
/// leaking connectivity listeners. It drains once immediately after
/// [init] (the "post-login" trigger) and again every time
/// [ConnectivityService] transitions from offline to online.
class AdventureSyncRunner {
  AdventureSyncRunner._();

  static final AdventureSyncRunner instance = AdventureSyncRunner._();

  AdventureApi? _adventureApi;
  AdventureWorldApi? _worldApi;
  ConnectivityService? _connectivity;
  OfflineLocalDb? _db;

  bool _listening = false;
  bool _wasOnline = true;
  bool _draining = false;

  /// Wires (or re-wires) the runner to its API clients + connectivity
  /// service. Safe to call repeatedly — only the first call attaches the
  /// connectivity listener.
  void init({
    required AdventureApi adventureApi,
    required AdventureWorldApi worldApi,
    required ConnectivityService connectivity,
  }) {
    _adventureApi = adventureApi;
    _worldApi = worldApi;
    if (!identical(_connectivity, connectivity)) {
      _connectivity?.removeListener(_onConnectivityChanged);
      _connectivity = connectivity;
      _wasOnline = connectivity.isOnline;
      connectivity.addListener(_onConnectivityChanged);
      _listening = true;
    } else if (!_listening) {
      _wasOnline = connectivity.isOnline;
      connectivity.addListener(_onConnectivityChanged);
      _listening = true;
    }
  }

  void _onConnectivityChanged() {
    final connectivity = _connectivity;
    if (connectivity == null) return;
    final isOnline = connectivity.isOnline;
    if (isOnline && !_wasOnline) {
      syncPending();
    }
    _wasOnline = isOnline;
  }

  /// Drains pending adventure writes oldest-first. Stops (without
  /// discarding remaining rows) on the first transient failure — a fresh
  /// connectivity event or the next [init] call will retry the rest.
  /// Permanent (4xx, excluding 401) failures are marked `failed` and
  /// skipped so one bad row can't block the whole queue.
  Future<int> syncPending() async {
    final adventureApi = _adventureApi;
    final worldApi = _worldApi;
    final connectivity = _connectivity;
    if (adventureApi == null || worldApi == null || connectivity == null) {
      return 0;
    }
    if (_draining || !connectivity.isOnline) return 0;

    _draining = true;
    var synced = 0;
    try {
      final db = _db ??= await OfflineLocalDb.open();
      final activeUserId = await ActiveAccount.userId();
      if (activeUserId == null) return 0;
      final sessionToken = SessionTokenStore.instance.token;
      if (sessionToken == null) return 0;
      await db.requeueInterruptedWrites(
          feature: 'adventure', ownerUserId: activeUserId);
      final rows = await db.getPendingWrites(
          feature: 'adventure', ownerUserId: activeUserId);
      for (final row in rows) {
        // The user may log out or switch accounts while a prior network
        // operation is awaiting completion. Never send the remaining queue
        // through another account's freshly installed API credentials.
        if (SessionTokenStore.instance.token != sessionToken ||
            await ActiveAccount.userId() != activeUserId) {
          break;
        }
        // A permanent server rejection must not be replayed indefinitely.
        if (row['status'] == 'failed') continue;
        final id = row['id'] as int;
        await db.markWriteSyncing(id);
        if (SessionTokenStore.instance.token != sessionToken ||
            await ActiveAccount.userId() != activeUserId) {
          await db.markWritePending(id);
          break;
        }

        final Map<String, dynamic> payload;
        try {
          payload = Map<String, dynamic>.from(
            jsonDecode(row['payload_json'] as String) as Map,
          );
        } catch (e) {
          await db.markWriteFailed(id, 'Invalid payload: $e');
          continue;
        }

        try {
          await _replay(
            opType: row['op_type'] as String,
            payload: payload,
            adventureApi: adventureApi,
            worldApi: worldApi,
          );
          await db.removeWrite(id);
          synced++;
        } on ApiException catch (e) {
          final status = e.statusCode;
          final permanent =
              status != null && status >= 400 && status < 500 && status != 401;
          if (permanent) {
            await db.markWriteFailed(id, e.message);
            continue;
          }
          await db.bumpWriteAttempt(id);
          if (status == 401 ||
              OfflineWritePolicy.canRetry(
                  feature: 'adventure', opType: row['op_type'] as String)) {
            await db.markWritePending(id);
          } else {
            await db.markWriteFailed(id, OfflineWritePolicy.uncertainOutcome);
          }
          break;
        } catch (e) {
          // Anything else (timeout, connection error, cast failure) is
          // treated as transient — stop draining, retry next run.
          await db.bumpWriteAttempt(id);
          if (OfflineWritePolicy.canRetry(
              feature: 'adventure', opType: row['op_type'] as String)) {
            await db.markWritePending(id);
          } else {
            await db.markWriteFailed(id, OfflineWritePolicy.uncertainOutcome);
          }
          break;
        }
      }
    } finally {
      _draining = false;
    }
    return synced;
  }

  Future<void> _replay({
    required String opType,
    required Map<String, dynamic> payload,
    required AdventureApi adventureApi,
    required AdventureWorldApi worldApi,
  }) async {
    switch (opType) {
      case 'avatar_select':
        await worldApi.selectAvatar(
          baseCode: payload['base_code'] as String,
          baseId: payload['base_id'] as String?,
        );
        return;
      case 'avatar_equip':
        await adventureApi.equipAvatar(payload);
        return;
      case 'avatar_buy':
        await adventureApi.buyCosmetic(payload['cosmetic_id'] as String);
        return;
      case 'progress_advance':
        await adventureApi.advance(
          payload['lesson_id'] as String,
          (payload['score'] as num).toDouble(),
        );
        return;
      case 'quest_claim':
        await adventureApi.claimQuest(payload['id'] as String);
        return;
      default:
        throw StateError('Unknown adventure pending-write op_type: $opType');
    }
  }
}
