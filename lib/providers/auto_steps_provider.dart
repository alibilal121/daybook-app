import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';

/// Counts today's steps from the phone's motion sensor and keeps the saved
/// "steps" setting up to date, so the Today and Body tabs no longer depend on
/// typing the number by hand. The user can switch it off in Settings; then the
/// manual number is used exactly as before.
///
/// iPhone: today's steps since midnight (Core Motion history).
/// Android: the sensor counts since boot, so the first reading of each day is
/// the baseline - steps taken before the app first reads it that day are missed.
class AutoStepsProvider extends ChangeNotifier with WidgetsBindingObserver {
  AutoStepsProvider(this._api, this._prefs);

  final ApiClient _api;
  final SharedPreferences _prefs;

  static const _kEnabled = 'auto_steps_enabled';
  static const _kDay = 'auto_steps_day';
  static const _kBase = 'auto_steps_base';

  // Lightweight native Core Motion / Android step-sensor bridge.
  // No HealthKit entitlement or third-party step plugin required.
  static const _stepsChannel = MethodChannel('com.erydu.book/steps');
  static const _stepEvents = EventChannel('com.erydu.book/steps_events');

  bool _enabled = true;
  bool _started = false;
  bool _denied = false;
  int? _steps;
  Timer? _timer;
  StreamSubscription<int>? _sub;
  int _lastPushed = -1;
  DateTime _lastPushAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get supported => !kIsWeb && (Platform.isIOS || Platform.isAndroid);
  bool get enabled => _enabled;
  bool get denied => _denied;

  /// Today's automatic count, or null when off / not available yet.
  int? get steps => _enabled ? _steps : null;

  /// Reads the saved on/off choice. Does not ask for any permission.
  void init() {
    _enabled = _prefs.getBool(_kEnabled) ?? true;
    WidgetsBinding.instance.addObserver(this);
  }

  /// Called when the Today tab opens: the motion permission is requested here,
  /// not at app start.
  Future<void> ensureStarted() async {
    if (!supported || !_enabled || _started) return;
    _started = true;
    try {
      if (Platform.isIOS) {
        await _readIos();
        _timer = Timer.periodic(const Duration(minutes: 1), (_) => _readIos());
      } else {
        await _startAndroid();
      }
    } catch (e) {
      debugPrint('auto steps start failed: $e');
    }
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    await _prefs.setBool(_kEnabled, value);
    if (value) {
      _denied = false;
      _started = false;
      await ensureStarted();
    } else {
      _stop();
    }
    notifyListeners();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _sub?.cancel();
    _sub = null;
    _started = false;
    _steps = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _enabled && _started) {
      if (Platform.isIOS) _readIos();
    }
  }

  Future<void> _readIos() async {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    try {
      final n = await _stepsChannel.invokeMethod<int>('stepsBetween', {
        'from': midnight.millisecondsSinceEpoch,
        'to': now.millisecondsSinceEpoch,
      });
      _denied = false;
      if (n != null) _set(n);
    } catch (e) {
      debugPrint('auto steps (iOS) unavailable: $e');
      _denied = true;
      notifyListeners();
    }
  }

  Future<void> _startAndroid() async {
    final status = await Permission.activityRecognition.request();
    if (!status.isGranted) {
      _denied = true;
      notifyListeners();
      return;
    }
    _sub = _stepEvents
        .receiveBroadcastStream()
        .map((event) => (event as num).toInt())
        .listen((total) {
      final now = DateTime.now();
      final today = '${now.year}-${now.month}-${now.day}';
      var base = _prefs.getInt(_kBase);
      if (_prefs.getString(_kDay) != today || base == null || total < base) {
        base = total; // new day, or the phone rebooted
        _prefs.setString(_kDay, today);
        _prefs.setInt(_kBase, base);
      }
      _set(total - base);
    }, onError: (_) {
      _denied = true;
      notifyListeners();
    });
  }

  void _set(int n) {
    if (n == _steps) return;
    _steps = n;
    notifyListeners();
    _push(n);
  }

  /// Saves the count to the same "steps" setting the Body tab uses, at most
  /// once a minute and only when it moved by a meaningful amount.
  Future<void> _push(int n) async {
    if (!_enabled) return;
    final now = DateTime.now();
    final newDay = n < _lastPushed;
    if (!newDay &&
        (n - _lastPushed < 20 ||
            now.difference(_lastPushAt) < const Duration(minutes: 1))) {
      return;
    }
    _lastPushed = n;
    _lastPushAt = now;
    try {
      await _api.post('/settings', data: {'key': 'steps', 'value': n});
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    super.dispose();
  }
}
