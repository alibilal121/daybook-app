import 'dart:io';

import 'package:daybook_app/core/auth/session_token_store.dart';
import 'package:daybook_app/core/db/offline_local_db.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final secureData = <String, String>{};
  late Directory temporary;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('erydu-offline-test-');
    await databaseFactoryFfi.setDatabasesPath(temporary.path);
    SharedPreferences.setMockInitialValues({'user': '{"id":42}'});
    secureData.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      final map = Map<String, dynamic>.from(call.arguments as Map);
      final key = map['key']?.toString();
      if (call.method == 'read') return secureData[key];
      if (call.method == 'write') {
        secureData[key!] = map['value'] as String;
        return null;
      }
      if (call.method == 'delete') {
        secureData.remove(key);
        return null;
      }
      throw PlatformException(code: 'unsupported');
    });
    await SessionTokenStore.instance
        .initialize(await SharedPreferences.getInstance());
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await temporary.delete(recursive: true);
  });

  test('queues cannot be replayed as a different account', () async {
    await SessionTokenStore.instance.save('active-token');
    final db = await OfflineLocalDb.open();
    await db.enqueueWrite(
        feature: 'school',
        opType: 'finish_lesson',
        payload: {'lesson_id': 'example'});
    expect(
        (await db.getPendingWrites(feature: 'school', ownerUserId: 42)).length,
        1);
    expect(
        await db.getPendingWrites(feature: 'school', ownerUserId: 43), isEmpty);

    final own = await db.getPendingWrites(feature: 'school', ownerUserId: 42);
    final id = own.single['id'] as int;
    await db.markWriteSyncing(id);
    expect(
        await db.getPendingWrites(feature: 'school', ownerUserId: 42), isEmpty);
    await db.requeueInterruptedWrites(feature: 'school', ownerUserId: 43);
    expect(
        await db.getPendingWrites(feature: 'school', ownerUserId: 42), isEmpty);
    await db.requeueInterruptedWrites(feature: 'school', ownerUserId: 42);
    final recovered =
        await db.getPendingWrites(feature: 'school', ownerUserId: 42);
    expect(recovered.length, 1);
    expect(recovered.single['status'], 'failed',
        reason: 'An uncertain school finish must not be replayed twice');
    expect(recovered.single['last_error'], contains('reconcile'));
    await db.close();
  });

  test('repeatable preference operation can recover after interruption',
      () async {
    await SessionTokenStore.instance.save('active-token');
    final db = await OfflineLocalDb.open();
    await db.enqueueWrite(
        feature: 'adventure',
        opType: 'avatar_select',
        payload: {'base_code': 'test'});
    final row =
        (await db.getPendingWrites(feature: 'adventure', ownerUserId: 42))
            .single;
    await db.markWriteSyncing(row['id'] as int);
    await db.requeueInterruptedWrites(feature: 'adventure', ownerUserId: 42);
    final recovered =
        (await db.getPendingWrites(feature: 'adventure', ownerUserId: 42))
            .single;
    expect(recovered['status'], 'pending');
    await db.close();
  });

  test('writes cannot be queued anonymously', () async {
    final db = await OfflineLocalDb.open();
    await expectLater(
      db.enqueueWrite(
          feature: 'adventure',
          opType: 'quest_claim',
          payload: {'id': 'quest'}),
      throwsStateError,
    );
    await db.close();
  });

  test('v2 upgrade preserves owned learning rows but quarantines unowned',
      () async {
    final path = '${temporary.path}/daybook_offline.db';
    final legacy = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
            version: 2,
            onCreate: (db, _) async {
              await db
                  .execute('CREATE TABLE learning_units (id TEXT PRIMARY KEY)');
              await db.execute('''
                CREATE TABLE pending_writes (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  feature TEXT NOT NULL,
                  op_type TEXT NOT NULL,
                  payload_json TEXT NOT NULL,
                  idempotency_key TEXT UNIQUE NOT NULL,
                  status TEXT NOT NULL DEFAULT 'pending',
                  attempt_count INTEGER NOT NULL DEFAULT 0,
                  last_error TEXT,
                  created_at TEXT NOT NULL,
                  updated_at TEXT NOT NULL
                )
              ''');
              for (final entry in <(String, String)>[
                ('learning', '{"user_id":42,"lesson_id":"abc"}'),
                ('school', '{"lesson_id":"abc"}'),
              ]) {
                await db.insert('pending_writes', {
                  'feature': entry.$1,
                  'op_type': 'finish_lesson',
                  'payload_json': entry.$2,
                  'idempotency_key': entry.$1,
                  'created_at': '2026-10-17',
                  'updated_at': '2026-10-17',
                });
              }
            }));
    await legacy.close();

    final upgraded = await OfflineLocalDb.open();
    expect(
        (await upgraded.getPendingWrites(feature: 'learning', ownerUserId: 42))
            .length,
        1);
    expect(await upgraded.getPendingWrites(feature: 'school', ownerUserId: 42),
        isEmpty);
    expect((await upgraded.getPendingWrites(feature: 'school')).length, 1);
    await upgraded.close();
  });
}
