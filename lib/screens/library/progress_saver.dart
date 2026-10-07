import 'dart:async';

/// Collects reading positions and sends the latest one every few seconds, and once more when the reader closes.
class ProgressSaver {
  ProgressSaver(this._send, {Duration every = const Duration(seconds: 4)}) {
    _timer = Timer.periodic(every, (_) => flush());
  }

  final Future<void> Function(Map<String, dynamic> position, int pct) _send;
  late final Timer _timer;
  Map<String, dynamic>? _pos;
  int _pct = 0;
  bool _dirty = false;

  int get pct => _pct;

  void update(Map<String, dynamic> position, int pct) {
    _pos = position;
    _pct = pct.clamp(0, 100);
    _dirty = true;
  }

  void flush() {
    final p = _pos;
    if (!_dirty || p == null) return;
    _dirty = false;
    _send(p, _pct).then((_) {}, onError: (_) {
      _dirty = true; // try again on the next tick
    });
  }

  void dispose() {
    _timer.cancel();
    flush();
  }
}

Map<String, dynamic>? positionOf(Object? v) {
  if (v is Map) return Map<String, dynamic>.from(v);
  return null;
}
