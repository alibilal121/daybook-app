import 'dart:async';

import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/network/connectivity_service.dart';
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

Map<String, dynamic> _message(int id,
        {int conversation = 1,
        int? replyToId,
        String body = 'Original question',
        bool deleted = false}) =>
    {
      'id': id,
      'conversationId': conversation,
      'senderId': 2,
      'senderUsername': 'Student',
      'body': body,
      'deleted': deleted,
      if (replyToId != null) 'replyToId': replyToId,
      'createdAt': '2026-10-18T10:00:00Z',
    };

class _Api extends ApiClient {
  _Api(super.prefs);
  List<Map<String, dynamic>> messages = [];
  Completer<Response>? sending;
  dynamic sentPayload;
  @override
  Future<Response> get(String path,
          {Map<String, dynamic>? queryParams}) async =>
      Response(
          requestOptions: RequestOptions(path: path),
          data: path.endsWith('/messages') ? messages : []);
  @override
  Future<Response> post(String path, {dynamic data}) async {
    sentPayload = data;
    return sending!.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Api api;
  late _Offline connection;
  late ChatProvider provider;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    api = _Api(prefs);
    connection = _Offline();
    provider = ChatProvider(api, prefs, connection);
  });
  tearDown(() {
    provider.dispose();
    connection.dispose();
  });

  test('ID-only direct replies resolve the quote after loading', () async {
    api.messages = [_message(1), _message(2, replyToId: 1, body: 'Answer')];
    await provider.loadMessages(1);
    final reply = provider.messagesFor(1).last;
    expect(reply.replyTo?.body, 'Original question');
    expect(reply.replyTo?.senderUsername, 'Student');
    api.messages = [_message(2, replyToId: 1, body: 'Answer')];
    await provider.loadMessages(1);
    expect(provider.messagesFor(1).single.replyTo?.body, 'Original question');
    await provider.loadMessages(1);
    expect(provider.messagesFor(1).single.replyTo?.body, 'Original question');
  });

  test('optimistic send and ID-only server response both retain the quote',
      () async {
    api.messages = [_message(1)];
    await provider.loadMessages(1);
    api.sending = Completer<Response>();
    final sending = provider.sendMessage(1, 'Answer', replyToId: 1);
    await Future<void>.delayed(Duration.zero);
    expect(provider.messagesFor(1).last.isPending, true);
    expect(provider.messagesFor(1).last.replyTo?.id, 1);
    expect(api.sentPayload, {'body': 'Answer', 'replyToId': 1});
    api.sending!.complete(Response(
        requestOptions: RequestOptions(path: '/send'),
        data: _message(2, replyToId: 1, body: 'Answer')));
    final sent = await sending;
    await Future<void>.delayed(Duration.zero);
    expect(sent?.replyTo?.body, 'Original question');
    expect(provider.messagesFor(1).last.replyTo?.body, 'Original question');
  });

  test(
      'quotes reflect deletion and never resolve from a different conversation',
      () async {
    api.messages = [_message(1, deleted: true), _message(2, replyToId: 1)];
    await provider.loadMessages(1);
    expect(provider.messagesFor(1).last.replyTo?.deleted, true);
    api.messages = [_message(1, conversation: 2), _message(2, replyToId: 1)];
    await provider.loadMessages(1);
    expect(provider.messagesFor(1).last.replyTo, isNull);
  });
}
