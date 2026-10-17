import 'dart:convert';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/active_account.dart';
import '../../../core/auth/session_token_store.dart';
import '../../../core/db/offline_local_db.dart';
import '../../../core/db/offline_write_policy.dart';
import '../../../core/network/connectivity_service.dart';
import 'school_api.dart';

/// Drains the `school` slice of `pending_writes` — the outbound queue
/// [SchoolProvider] fills when a block-answer save, attempt log, or lesson
/// finish fails (or is made while offline). Mirrors
/// `AdventureSyncRunner` exactly: a process-wide singleton, cheap/idempotent
/// [init], drains once on init and again on every offline→online transition.
class SchoolSyncRunner {
  SchoolSyncRunner._();

  static final SchoolSyncRunner instance = SchoolSyncRunner._();

  SchoolApi? _api;
  ConnectivityService? _connectivity;
  OfflineLocalDb? _db;

  bool _listening = false;
  bool _wasOnline = true;
  bool _draining = false;

  void init({
    required SchoolApi api,
    required ConnectivityService connectivity,
  }) {
    _api = api;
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

  /// Drains pending school writes oldest-first. Stops (without discarding
  /// remaining rows) on the first transient failure — a fresh connectivity
  /// event or the next [init] call retries the rest. Permanent (4xx,
  /// excluding 401) failures are marked `failed` and skipped so one bad
  /// row can't block the whole queue.
  Future<int> syncPending() async {
    final api = _api;
    final connectivity = _connectivity;
    if (api == null || connectivity == null) return 0;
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
          feature: 'school', ownerUserId: activeUserId);
      final rows = await db.getPendingWrites(
          feature: 'school', ownerUserId: activeUserId);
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
              opType: row['op_type'] as String, payload: payload, api: api);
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
                  feature: 'school', opType: row['op_type'] as String)) {
            await db.markWritePending(id);
          } else {
            await db.markWriteFailed(id, OfflineWritePolicy.uncertainOutcome);
          }
          break;
        } catch (e) {
          await db.bumpWriteAttempt(id);
          if (OfflineWritePolicy.canRetry(
              feature: 'school', opType: row['op_type'] as String)) {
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
    required SchoolApi api,
  }) async {
    switch (opType) {
      case 'block_answer':
        await api.saveBlockAnswer(
          payload['lesson_id'] as String,
          payload['block_id'] as String,
          isCorrect: payload['is_correct'] as bool,
          answerJson: Map<String, dynamic>.from(
              payload['answer_json'] as Map? ?? const {}),
        );
        return;
      case 'log_attempt':
        await api.logAttempt(payload);
        return;
      case 'finish_lesson':
        await api.finishLesson(payload['lesson_id'] as String);
        return;
      default:
        throw StateError('Unknown school pending-write op_type: $opType');
    }
  }
}
