import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// App-wide connectivity status. Wraps `connectivity_plus` (interface-level
/// signal — Wi-Fi/cellular "connected") with a lightweight reachability
/// probe against the API host, so "Wi-Fi connected but no internet" (a
/// captive portal, a dead router) doesn't falsely read as online.
///
/// Watched via `context.watch<ConnectivityService>()` by the offline banner
/// and by feature repositories deciding whether to read from the network
/// or fall back to the local cache.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService({Dio? probeClient})
      : _probeClient = probeClient ??
            Dio(BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: _probeTimeout,
              receiveTimeout: _probeTimeout,
            )) {
    _sub = Connectivity().onConnectivityChanged.listen(_onInterfaceChanged);
    _probe();
  }

  static const _probeTimeout = Duration(seconds: 4);
  static const _debounce = Duration(milliseconds: 400);

  final Dio _probeClient;

  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _debounceTimer;

  int _probeGeneration = 0;
  bool _disposed = false;
  bool _isOnline = true;
  bool get isOnline => _isOnline;

  void _onInterfaceChanged(List<ConnectivityResult> results) {
    _debounceTimer?.cancel();
    ++_probeGeneration;
    if (results.every((r) => r == ConnectivityResult.none)) {
      // No interface at all — no need to probe, definitely offline.
      _setOnline(false);
      return;
    }
    // Interface present, but that doesn't guarantee real internet —
    // confirm with a reachability probe.
    _debounceTimer = Timer(_debounce, _probe);
  }

  Future<void> _probe() async {
    final generation = ++_probeGeneration;
    void publish(bool value) {
      if (!_disposed && generation == _probeGeneration) _setOnline(value);
    }

    try {
      // Airplane-mode startup should use downloads immediately, without a
      // reachability timeout. An older successful probe cannot undo a cut.
      final interfaces = await Connectivity().checkConnectivity();
      if (_disposed || generation != _probeGeneration) return;
      if (interfaces.every((r) => r == ConnectivityResult.none)) {
        publish(false);
        return;
      }
      await _probeClient.get('/health');
      publish(true);
    } on DioException catch (e) {
      publish(e.response != null);
    } catch (_) {
      publish(false);
    }
  }

  void _setOnline(bool value) {
    if (_isOnline == value) return;
    _isOnline = value;
    notifyListeners();
  }

  /// Force an immediate re-check (e.g. pull-to-refresh, retry button).
  Future<void> checkNow() => _probe();

  @override
  void dispose() {
    _disposed = true;
    ++_probeGeneration;
    _probeClient.close(force: true);
    _debounceTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
