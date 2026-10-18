import 'package:flutter/widgets.dart';
import 'l10n.dart';

/// Translate predefined display labels while preserving user content and song titles.
String uiSystemLabel(BuildContext context, Object? value) {
  final text = value?.toString() ?? '';
  final key = switch (text.toLowerCase()) {
    'study' => 'ui.system.study',
    'lo-fi' => 'ui.system.lofi',
    'piano' => 'ui.system.piano',
    'nature' => 'ui.system.nature',
    'the seeker' => 'ui.system.seeker',
    'the keeper' => 'ui.system.keeper',
    'the scholar' => 'ui.system.scholar',
    'high' => 'ui.system.high',
    'medium' => 'ui.system.medium',
    'low' => 'ui.system.low',
    _ => null,
  };
  return key == null ? text : context.t(key);
}
