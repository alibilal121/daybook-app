import 'dart:async';
import 'package:daybook_app/core/network/connectivity_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class ProbeAdapter implements HttpClientAdapter {
  final started = Completer<void>();
  final response = Completer<ResponseBody>();
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    if (!started.isCompleted) started.complete();
    return response.future;
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const method = MethodChannel('dev.fluttercommunity.plus/connectivity');
  const events = MethodChannel('dev.fluttercommunity.plus/connectivity_status');
  var interfaces = ['none'];
  setUp(() {
    interfaces = ['none'];
    binding.defaultBinaryMessenger
        .setMockMethodCallHandler(method, (_) async => interfaces);
    binding.defaultBinaryMessenger
        .setMockMethodCallHandler(events, (_) async => null);
  });
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(method, null);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(events, null);
  });

  test(
      'airplane-mode startup marks offline without waiting for a health request',
      () async {
    final adapter = ProbeAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final service = ConnectivityService(probeClient: dio);
    await Future<void>.delayed(Duration.zero);
    expect(service.isOnline, false);
    expect(adapter.started.isCompleted, false);
    service.dispose();
  });

  test(
      'an old successful probe cannot restore online after interfaces disconnect',
      () async {
    interfaces = ['wifi'];
    final adapter = ProbeAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com'))
      ..httpClientAdapter = adapter;
    final service = ConnectivityService(probeClient: dio);
    await adapter.started.future;
    binding.channelBuffers.push('dev.fluttercommunity.plus/connectivity_status',
        const StandardMethodCodec().encodeSuccessEnvelope(['none']), (_) {});
    await Future<void>.delayed(Duration.zero);
    expect(service.isOnline, false);
    adapter.response.complete(ResponseBody.fromString('{}', 200));
    await Future<void>.delayed(Duration.zero);
    expect(service.isOnline, false);
    service.dispose();
  });
}
