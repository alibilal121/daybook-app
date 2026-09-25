import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:flutter/foundation.dart';

/// Thin wrapper around app_badge_plus — the home-screen icon badge is a
/// nice-to-have, never something that should throw or block a caller on
/// an unsupported platform/launcher.
class AppBadgeService {
  AppBadgeService._();

  static bool? _supported;

  static Future<void> update(int count) async {
    try {
      _supported ??= await AppBadgePlus.isSupported();
      if (_supported != true) return;
      await AppBadgePlus.updateBadge(count < 0 ? 0 : count);
    } catch (e) {
      debugPrint('AppBadgeService.update: $e');
    }
  }
}
