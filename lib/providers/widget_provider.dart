import 'package:flutter/material.dart';

import '../core/api/api_client.dart';
import '../models/widget.dart';

class WidgetProvider extends ChangeNotifier {
  WidgetProvider(this._api);
  final ApiClient _api;
  List<WidgetModel> _allWidgets = [];
  List<WidgetModel> _installedWidgets = [];
  bool _loading = false;

  List<WidgetModel> get allWidgets => _allWidgets;
  List<WidgetModel> get installedWidgets => _installedWidgets;
  bool get loading => _loading;

  Future<void> loadAllWidgets() async {
    _loading = true;
    notifyListeners();
    try {
      final response = await _api.get('/widgets');
      _allWidgets =
          (response.data as List).map((w) => WidgetModel.fromJson(w)).toList();
    } catch (e) {
      print('Error loading widgets: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadInstalledWidgets() async {
    try {
      final response = await _api.get('/widgets/user/installed');
      _installedWidgets =
          (response.data as List).map((w) => WidgetModel.fromJson(w)).toList();
      notifyListeners();
    } catch (e) {
      print('Error loading installed widgets: $e');
    }
  }

  Future<bool> installWidget(String widgetId) async {
    try {
      await _api.post('/widgets/$widgetId/install');
      await loadInstalledWidgets();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> uninstallWidget(String widgetId) async {
    try {
      await _api.delete('/widgets/$widgetId/uninstall');
      await loadInstalledWidgets();
      return true;
    } catch (e) {
      return false;
    }
  }
}
