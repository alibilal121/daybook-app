import 'dart:async';

import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/network/connectivity_service.dart';
import 'package:daybook_app/models/chat.dart';
import 'package:daybook_app/providers/chat_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Offline extends ChangeNotifier implements ConnectivityService {
  @override
  bool get isOnline => false;
  @override
  Future<void> checkNow() async {}
}

class _Api extends ApiClient {
  _Api(super.prefs);
  final requests = <String>[];
  Completer<Response>? gate;
  @override
  Future<Response> get(String path, {Map<String, dynamic>? queryParams}) async {
    requests.add(path);
    expect(queryParams, {'limit': 8});
    if (gate != null) return gate!.future;
    return response();
  }

  Response response() =>
      Response(requestOptions: RequestOptions(path: '/preview'), data: [
        {
          'id': 9,
          'conversationId': 1,
          'senderId': 42,
          'senderUsername': 'Student',
          'body': 'Private message',
          'createdAt': '2026-10-18T10:00:00Z'
        },
      ]);

  @override
  Future<Response> post(String path, {dynamic data}) async =>
      throw StateError('A preview must not write: $path');
}

class _Provider extends ChatProvider {
  _Provider(super.api, super.prefs, super.connectivity);
  final conversation = Conversation(id: 1, type: 'direct', unreadCount: 3);
  List<ChatMessage> cached = [];
  @override
  Future<void> init() async {} // No native database or socket in these tests.
  @override
  Conversation? conversationById(int id) => id == 1 ? conversation : null;
  @override
  List<ChatMessage> messagesFor(int id) => cached;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Api api;
  late _Offline connectivity;
  late _Provider provider;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    api = _Api(prefs);
    connectivity = _Offline();
    provider = _Provider(api, prefs, connectivity);
  });
  tearDown(() {
    provider.dispose();
    connectivity.dispose();
  });

  test('signed-out and unknown conversations never issue preview requests',
      () async {
    expect(await provider.previewMessages(1), isEmpty);
    await provider.bindUser(42);
    expect(await provider.previewMessages(999), isEmpty);
    expect(api.requests, isEmpty);
  });

  test('preview fetch does not alter unread counts, thread state or caches',
      () async {
    await provider.bindUser(42);
    var notifications = 0;
    provider.addListener(() => notifications++);
    final messages = await provider.previewMessages(1);
    expect(messages.single.isMe, true);
    expect(api.requests, ['/chat/conversations/1/messages']);
    expect(provider.conversation.unreadCount, 3);
    expect(provider.messagesFor(1), isEmpty);
    expect(provider.loadingThread, false);
    expect(notifications, 0);
  });

  test('loaded conversation previews work without network access', () async {
    await provider.bindUser(42);
    provider.cached = [
      ChatMessage(
          id: 3,
          conversationId: 1,
          senderId: 2,
          senderUsername: 'Friend',
          body: 'Cached',
          createdAt: DateTime(2026))
    ];
    final messages = await provider.previewMessages(1);
    expect(messages.single.body, 'Cached');
    expect(api.requests, isEmpty);
  });

  test('logout discards an in-flight preview response', () async {
    await provider.bindUser(42);
    api.gate = Completer<Response>();
    final pending = provider.previewMessages(1);
    await Future<void>.delayed(Duration.zero);
    expect(api.requests, hasLength(1));
    await provider.endSession();
    api.gate!.complete(api.response());
    expect(await pending, isEmpty);
  });

  test('account switch discards an in-flight preview response', () async {
    await provider.bindUser(42);
    api.gate = Completer<Response>();
    final pending = provider.previewMessages(1);
    await Future<void>.delayed(Duration.zero);
    await provider.bindUser(43);
    api.gate!.complete(api.response());
    expect(await pending, isEmpty);
  });
}
