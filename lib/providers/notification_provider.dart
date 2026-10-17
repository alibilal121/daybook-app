import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import '../models/notification.dart';

class NotificationProvider extends ChangeNotifier {
  NotificationProvider(this._api);
  final ApiClient _api;

  List<AppNotification> _items = [];
  int _unread = 0;
  bool _loading = false;
  bool _loaded = false;
  int _accountGeneration = 0;

  void clearSession() {
    _accountGeneration++;
    _items = [];
    _unread = 0;
    _loaded = false;
    _loading = false;
    notifyListeners();
  }

  List<AppNotification> get items => List.unmodifiable(_items);
  int get unreadCount => _unread;
  bool get loading => _loading;
  bool get loaded => _loaded;

  Future<void> load() async {
    final generation = _accountGeneration;
    _loading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        _api.get('/notifications?limit=30'),
        _api.get('/notifications/unread-count'),
      ]);
      final list = (results[0].data as List)
          .map((j) => AppNotification.fromJson(j as Map<String, dynamic>))
          .toList();
      if (generation != _accountGeneration) return;
      _items = list;
      _unread = (results[1].data?['count'] as int?) ?? 0;
      _loaded = true;
    } catch (e) {
      debugPrint('notifications load: $e');
    } finally {
      if (generation == _accountGeneration) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshCount() async {
    final generation = _accountGeneration;
    try {
      final r = await _api.get('/notifications/unread-count');
      if (generation != _accountGeneration) return;
      _unread = (r.data?['count'] as int?) ?? _unread;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markRead(int id) async {
    try {
      await _api.post('/notifications/$id/read');
      final idx = _items.indexWhere((n) => n.id == id);
      if (idx >= 0 && _items[idx].isUnread) {
        final old = _items[idx];
        _items[idx] = AppNotification(
          id: old.id,
          type: old.type,
          category: old.category,
          title: old.title,
          body: old.body,
          icon: old.icon,
          imageUrl: old.imageUrl,
          actionUrl: old.actionUrl,
          readAt: DateTime.now(),
          createdAt: old.createdAt,
        );
        _unread = _unread > 0 ? _unread - 1 : 0;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    try {
      await _api.post('/notifications/mark-all-read');
      _items = _items
          .map((n) => AppNotification(
                id: n.id,
                type: n.type,
                category: n.category,
                title: n.title,
                body: n.body,
                icon: n.icon,
                imageUrl: n.imageUrl,
                actionUrl: n.actionUrl,
                readAt: n.readAt ?? DateTime.now(),
                createdAt: n.createdAt,
              ))
          .toList();
      _unread = 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> remove(int id) async {
    try {
      await _api.delete('/notifications/$id');
      final wasUnread = _items.any((n) => n.id == id && n.isUnread);
      _items = _items.where((n) => n.id != id).toList();
      if (wasUnread && _unread > 0) _unread--;
      notifyListeners();
    } catch (_) {}
  }
}
