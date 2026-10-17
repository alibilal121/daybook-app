import 'dart:async';

import 'package:dio/dio.dart';
import 'package:daybook_app/core/auth/active_account.dart';
import 'package:daybook_app/core/auth/auth_provider.dart';
import 'package:daybook_app/core/auth/session_token_store.dart';
import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/api/api_exception.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RejectingAdapter implements HttpClientAdapter {
  _RejectingAdapter({this.waitForRelease = false});
  final bool waitForRelease;
  final Completer<void> release = Completer<void>();
  String? authorization;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    authorization = options.headers['Authorization']?.toString();
    if (waitForRelease) await release.future;
    return ResponseBody.fromString('{"error":"expired"}', 401, headers: {
      'content-type': ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final storage = <String, String>{};
  var failDelete = false;
  Completer<void>? deleteGate;
  Completer<void>? deleteStarted;

  setUp(() async {
    storage.clear();
    failDelete = false;
    deleteGate = null;
    deleteStarted = null;
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      final values = Map<String, dynamic>.from(call.arguments as Map);
      final key = values['key']?.toString();
      switch (call.method) {
        case 'read':
          return storage[key];
        case 'write':
          storage[key!] = values['value'] as String;
          return null;
        case 'delete':
          if (deleteGate != null) {
            deleteStarted?.complete();
            await deleteGate!.future;
          }
          if (failDelete) {
            throw PlatformException(code: 'keychain-locked');
          }
          storage.remove(key);
          return null;
      }
      throw PlatformException(code: 'unexpected', message: call.method);
    });
    final prefs = await SharedPreferences.getInstance();
    await SessionTokenStore.instance.initialize(prefs);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('legacy preference token migrates to secure storage before removal',
      () async {
    SharedPreferences.setMockInitialValues({
      'token': 'existing-session',
      'user': '{"id":42}',
    });
    final prefs = await SharedPreferences.getInstance();
    await SessionTokenStore.instance.initialize(prefs);
    expect(SessionTokenStore.instance.token, 'existing-session');
    expect(prefs.getString('token'), isNull);
    expect(storage.values, contains('existing-session'));
    expect(await ActiveAccount.userId(), 42);
  });

  test('new token never persists to ordinary preferences', () async {
    final prefs = await SharedPreferences.getInstance();
    await SessionTokenStore.instance.save('secure-only-session');
    expect(SessionTokenStore.instance.token, 'secure-only-session');
    expect(prefs.getString('token'), isNull);
    expect(storage.values, contains('secure-only-session'));
  });

  test('failed native token deletion never restores a signed-out session',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await SessionTokenStore.instance.save('old-session');
    failDelete = true;
    await expectLater(
        SessionTokenStore.instance.clear(), throwsA(isA<PlatformException>()));
    expect(SessionTokenStore.instance.token, isNull);
    expect(prefs.getBool('erydu_session_signed_out_locally'), true);
    await SessionTokenStore.instance.initialize(prefs);
    expect(SessionTokenStore.instance.token, isNull);
    expect(prefs.getBool('erydu_session_signed_out_locally'), true);
    failDelete = false;
    await SessionTokenStore.instance.initialize(prefs);
    expect(SessionTokenStore.instance.token, isNull);
    expect(storage, isEmpty);
    expect(prefs.getBool('erydu_session_signed_out_locally'), isNull);
  });

  test('a delayed logout deletion cannot erase a newer login token', () async {
    await SessionTokenStore.instance.save('old-token');
    deleteGate = Completer<void>();
    deleteStarted = Completer<void>();
    final loggingOut = SessionTokenStore.instance.clear();
    await deleteStarted!.future;
    final loggingIn = SessionTokenStore.instance.save('new-token');
    deleteGate!.complete();
    await loggingOut;
    await loggingIn;
    expect(SessionTokenStore.instance.token, 'new-token');
    expect(storage.values, contains('new-token'));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('erydu_session_signed_out_locally'), isNull);
  });

  test('stale unauthorized response cannot clear newer token', () async {
    await SessionTokenStore.instance.save('new-session');
    expect(
        await SessionTokenStore.instance.clearIfCurrent('old-session'), false);
    expect(SessionTokenStore.instance.token, 'new-session');
    expect(
        await SessionTokenStore.instance.clearIfCurrent('new-session'), true);
    expect(SessionTokenStore.instance.token, isNull);
    expect(storage, isEmpty);
  });

  test('account identity fails closed without a valid session', () async {
    SharedPreferences.setMockInitialValues({'user': '{"id":42}'});
    expect(await ActiveAccount.userId(), isNull);
    await SessionTokenStore.instance.save('active-session');
    expect(await ActiveAccount.userId(), 42);
    await SessionTokenStore.instance.clear();
    expect(await ActiveAccount.userId(), isNull);
  });

  test('401 invalidates current secure session and invokes cleanup', () async {
    final prefs = await SharedPreferences.getInstance();
    await SessionTokenStore.instance.save('expired-token');
    await prefs.setString('user', '{"id":42,"username":"tester"}');
    final api = ApiClient(prefs);
    final adapter = _RejectingAdapter();
    api.dio.httpClientAdapter = adapter;
    final auth = AuthProvider(api, prefs);
    var cleaned = 0;
    auth.onSessionEnded = () async => cleaned++;
    await expectLater(api.get('/private'), throwsA(isA<ApiException>()));
    expect(adapter.authorization, 'Bearer expired-token');
    expect(SessionTokenStore.instance.token, isNull);
    expect(prefs.getString('user'), isNull);
    expect(auth.isAuthenticated, false);
    expect(cleaned, 1);
    auth.dispose();
  });

  test('late 401 for old token cannot sign out a newer session', () async {
    final prefs = await SharedPreferences.getInstance();
    await SessionTokenStore.instance.save('old-token');
    final api = ApiClient(prefs);
    final adapter = _RejectingAdapter(waitForRelease: true);
    api.dio.httpClientAdapter = adapter;
    final request = api.get('/private');
    while (adapter.authorization == null) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    await SessionTokenStore.instance.save('new-token');
    await prefs.setString('user', '{"id":99,"username":"new"}');
    adapter.release.complete();
    await expectLater(request, throwsA(isA<ApiException>()));
    expect(SessionTokenStore.instance.token, 'new-token');
    expect(prefs.getString('user'), contains('"id":99'));
  });

  test('logout clears token, stored user, and session resources', () async {
    final prefs = await SharedPreferences.getInstance();
    await SessionTokenStore.instance.save('active-session');
    await prefs.setString('user', '{"id":42,"username":"test"}');
    final auth = AuthProvider(ApiClient(prefs), prefs);
    var cleanups = 0;
    auth.onSessionEnded = () async => cleanups++;
    await auth.logout();
    expect(cleanups, 1);
    expect(auth.isAuthenticated, false);
    expect(SessionTokenStore.instance.token, isNull);
    expect(prefs.getString('user'), isNull);
    auth.dispose();
  });
}
