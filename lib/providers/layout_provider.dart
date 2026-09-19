import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api/api_client.dart';
import '../models/widget_layout.dart';

class LayoutProvider extends ChangeNotifier {
  LayoutProvider(this._api, this._prefs) {
    _load();
  }
  final ApiClient _api;
  final SharedPreferences _prefs;
  UserLayout _layout = UserLayout.empty();
  bool _isLoading = false;
  bool _isEditMode = false;

  UserLayout get layout => _layout;
  bool get isLoading => _isLoading;
  bool get isEditMode => _isEditMode;

  // ── Local storage key ────────────────────────────────────────────────────
  static const _localKey = 'user_widget_layout';

  // ── Load ─────────────────────────────────────────────────────────────────
  Future<void> _load() async {
    _isLoading = true;
    notifyListeners();

    // 1. Try local cache first (fast)
    final localJson = _prefs.getString(_localKey);
    if (localJson != null && localJson.isNotEmpty) {
      try {
        _layout = UserLayout.fromJson(
          Map<String, dynamic>.from(json.decode(localJson)),
        );
        notifyListeners();
      } catch (_) {}
    }

    // 2. Try server (source of truth)
    try {
      final res = await _api.get('/settings');
      final data = res.data;
      if (data is Map && data['widget_layout'] != null) {
        final raw = data['widget_layout'];
        final map = raw is String
            ? Map<String, dynamic>.from(json.decode(raw))
            : Map<String, dynamic>.from(raw);
        _layout = UserLayout.fromJson(map);
        await _saveLocal();
        notifyListeners();
      }
    } catch (_) {
      // Offline or first run — keep local
    }

    _isLoading = false;
    notifyListeners();
  }

  // ── Save ─────────────────────────────────────────────────────────────────
  Future<void> _saveLocal() async {
    await _prefs.setString(_localKey, json.encode(_layout.toJson()));
  }

  Future<void> _saveRemote() async {
    try {
      await _api.post('/settings', data: {
        'key': 'widget_layout',
        'value': _layout.toJson(),
      });
    } catch (e) {
      debugPrint('Save layout to server failed: $e');
    }
  }

  Future<void> _persist() async {
    await _saveLocal();
    notifyListeners();
    // Fire-and-forget server sync
    _saveRemote();
  }

  // ── Mutations ────────────────────────────────────────────────────────────

  /// Place a widget in a specific zone.
  Future<void> placeWidget(String widgetId, WidgetZone zone) async {
    // Get current max order in target zone
    final inZone = _layout.inZone(zone);
    final nextOrder = inZone.isEmpty
        ? 0
        : inZone.map((p) => p.order).reduce((a, b) => a > b ? a : b) + 1;

    _layout = _layout.upsert(
      WidgetPlacement(
        widgetId: widgetId,
        zone: zone,
        order: nextOrder,
      ),
    );
    await _persist();
  }

  /// Hide a widget (installed but not shown).
  Future<void> hideWidget(String widgetId) async {
    await placeWidget(widgetId, WidgetZone.hidden);
  }

  /// Remove a widget from layout entirely (uninstall).
  Future<void> removeWidget(String widgetId) async {
    _layout = _layout.remove(widgetId);
    await _persist();
  }

  /// Reorder widgets within a zone.
  Future<void> reorderZone(WidgetZone zone, List<String> orderedIds) async {
    _layout = _layout.reorderZone(zone, orderedIds);
    await _persist();
  }

  /// Move a widget to a new zone and position.
  Future<void> moveWidget(
    String widgetId,
    WidgetZone toZone,
    int toIndex,
  ) async {
    final toList = _layout
        .inZone(toZone)
        .where((p) => p.widgetId != widgetId)
        .map((p) => p.widgetId)
        .toList();
    if (toIndex > toList.length) toIndex = toList.length;
    toList.insert(toIndex, widgetId);

    // First place in zone at new order
    _layout = _layout.upsert(
      WidgetPlacement(
        widgetId: widgetId,
        zone: toZone,
        order: toIndex,
      ),
    );
    // Then reorder all in that zone
    _layout = _layout.reorderZone(toZone, toList);
    await _persist();
  }

  // ── Edit mode ────────────────────────────────────────────────────────────
  void setEditMode(bool on) {
    if (_isEditMode == on) return;
    _isEditMode = on;
    notifyListeners();
  }

  void toggleEditMode() => setEditMode(!_isEditMode);

  /// Reset layout to default (all installed widgets on home grid).
  Future<void> resetLayout(List<String> installedIds) async {
    final newList = <WidgetPlacement>[];
    for (var i = 0; i < installedIds.length; i++) {
      newList.add(
        WidgetPlacement(
          widgetId: installedIds[i],
          zone: WidgetZone.homeGrid,
          order: i,
        ),
      );
    }
    _layout = UserLayout(placements: newList);
    await _persist();
  }
}
