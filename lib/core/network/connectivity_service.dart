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
  ConnectivityService() {
    _sub = Connectivity().onConnectivityChanged.listen(_onInterfaceChanged);
    _probe();
  }

  static const _probeTimeout = Duration(seconds: 4);
  static const _debounce = Duration(milliseconds: 400);

  final Dio _probeClient = Dio(BaseOptions(
    baseUrl: AppConfig.apiBaseUrl,
    connectTimeout: _probeTimeout,
    receiveTimeout: _probeTimeout,
  ));

  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _debounceTimer;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  void _onInterfaceChanged(List<ConnectivityResult> results) {
    _debounceTimer?.cancel();
    if (results.every((r) => r == ConnectivityResult.none)) {
      // No interface at all — no need to probe, definitely offline.
      _debounceTimer = Timer(_debounce, () => _setOnline(false));
      return;
    }
    // Interface present, but that doesn't guarantee real internet —
    // confirm with a reachability probe.
    _debounceTimer = Timer(_debounce, _probe);
  }

  Future<void> _probe() async {
    try {
      await _probeClient.get('/health');
      _setOnline(true);
    } on DioException catch (e) {
      // Any HTTP response — even a 404 if /health doesn't exist — proves
      // the host is reachable. Only a connection-level failure (timeout,
      // DNS, refused) means we're actually offline.
      _setOnline(e.response != null);
    } catch (_) {
      _setOnline(false);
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
    _debounceTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
