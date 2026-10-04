import 'exercise.dart';

/// Presentation labels only. Canonical options and original pair IDs remain
/// the grading source; target-language strings cannot be translated here.
List<String>? matchingSupportLabels(Exercise exercise, String languageCode) {
  if (languageCode != 'ar' ||
      !const ['match', 'matching'].contains(exercise.type)) {
    return null;
  }
  final original = exercise.options;
  final ar = exercise.metadata['ar'];
  final translated = ar is Map ? ar['options'] : null;
  if (original == null ||
      original.isEmpty ||
      original.length.isOdd ||
      translated is! List ||
      translated.length != original.length) {
    return null;
  }
  final meanings = <String>{};
  for (var index = 0; index < original.length; index++) {
    final value = translated[index];
    if (value is! String || value.trim().isEmpty) return null;
    if (index.isEven && value != original[index]) return null;
    if (index.isOdd && !meanings.add(value.trim().toLowerCase())) return null;
  }
  return List<String>.unmodifiable(translated.cast<String>());
}
