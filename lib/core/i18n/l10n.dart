import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import 'app_strings.dart';

/// Shortcut so a screen can write `context.t('adv.quests')` instead of
/// `context.watch<LocaleProvider>().strings.t('adv.quests')`.
///
/// Uses `read` (not `watch`) so it's safe to call from BOTH `build()` methods
/// AND async callbacks like button handlers. The tree still rebuilds on locale
/// change because MaterialApp listens to LocaleProvider at the top level.
extension L10nContext on BuildContext {
  /// Translate `key` in the current locale.
  String t(String key, [Map<String, String>? params]) =>
      read<LocaleProvider>().strings.t(key, params);

  /// Direct access for `.has()` / `.tp()` / `.keys` when needed.
  AppStrings get strings => read<LocaleProvider>().strings;
}
