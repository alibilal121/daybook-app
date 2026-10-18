import 'dart:io';

import 'package:daybook_app/core/db/chat_local_db.dart';
import 'package:daybook_app/models/chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory directory;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('erydu-chat-ownership-');
    await databaseFactoryFfi.setDatabasesPath(directory.path);
  });
  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('account A conversation never appears in account B local cache',
      () async {
    final first = await ChatLocalDb.open(userId: 42);
    await first.upsertConversation(
      Conversation(id: 123, type: 'direct', title: 'Private A'),
    );
    await first.close();

    final second = await ChatLocalDb.open(userId: 43);
    expect(await second.getConversations(), isEmpty);
    await second.upsertConversation(
      Conversation(id: 456, type: 'direct', title: 'Private B'),
    );
    await second.close();

    final firstAgain = await ChatLocalDb.open(userId: 42);
    final conversations = await firstAgain.getConversations();
    expect(conversations.length, 1);
    expect(conversations.single.title, 'Private A');
    expect(conversations.single.id, 123);
    await firstAgain.close();

    expect(
        File('${directory.path}/daybook_chat_user_42.db').existsSync(), true);
    expect(
        File('${directory.path}/daybook_chat_user_43.db').existsSync(), true);
  });

  test('legacy shared chat file is never opened or deleted', () async {
    final legacy = File('${directory.path}/daybook_chat.db');
    await legacy.writeAsString('legacy cache preserved');
    final isolated = await ChatLocalDb.open(userId: 42);
    expect(await isolated.getConversations(), isEmpty);
    await isolated.close();
    expect(await legacy.readAsString(), 'legacy cache preserved');
  });

  test('invalid account id is rejected before database access', () async {
    await expectLater(ChatLocalDb.open(userId: 0), throwsArgumentError);
    await expectLater(ChatLocalDb.open(userId: -1), throwsArgumentError);
  });
}
