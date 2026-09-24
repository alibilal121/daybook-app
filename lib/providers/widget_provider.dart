import 'package:flutter/material.dart';

import '../core/api/api_client.dart';
import '../models/widget.dart';

class WidgetProvider extends ChangeNotifier {
  WidgetProvider(this._api);
  final ApiClient _api;
  List<WidgetModel> _allWidgets = [];
  List<WidgetModel> _installedWidgets = [];
  bool _loading = false;
  bool _loadFailed = false;
  bool _installedLoadFailed = false;

  List<WidgetModel> get allWidgets => _allWidgets;
  List<WidgetModel> get installedWidgets => _installedWidgets;
  bool get loading => _loading;
  bool get loadFailed => _loadFailed;
  bool get installedLoadFailed => _installedLoadFailed;

  Future<void> loadAllWidgets() async {
    _loading = true;
    notifyListeners();
    try {
      final response = await _api.get('/widgets');
      _allWidgets = (response.data as List)
          .map((w) => WidgetModel.fromJson(w as Map<String, dynamic>))
          .toList();
      _loadFailed = false;
    } catch (e) {
      debugPrint('Error loading widgets: $e');
      _loadFailed = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadInstalledWidgets() async {
    try {
      final response = await _api.get('/widgets/user/installed');
      _installedWidgets = (response.data as List)
          .map((w) => WidgetModel.fromJson(w as Map<String, dynamic>))
          .toList();
      _installedLoadFailed = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading installed widgets: $e');
      _installedLoadFailed = true;
      notifyListeners();
    }
  }

  Future<bool> installWidget(String widgetId) async {
    try {
      await _api.post('/widgets/$widgetId/install');
      await loadInstalledWidgets();
      return true;
    } catch (e) {
      debugPrint('Error installing widget: $e');
      return false;
    }
  }

  Future<bool> uninstallWidget(String widgetId) async {
    try {
      await _api.delete('/widgets/$widgetId/uninstall');
      await loadInstalledWidgets();
      return true;
    } catch (e) {
      debugPrint('Error uninstalling widget: $e');
      return false;
    }
  }
}
