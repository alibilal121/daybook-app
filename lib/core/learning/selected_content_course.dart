import '../../models/course.dart';

/// Matches the React selectedStoryCourse lookup: prefer the saved course,
/// but only if it actually belongs to the saved learning language.
/// UI locale (Arabic/English) is deliberately unrelated to course language.
Course? selectedContentCourse(
  List<Course> courses, {
  String? courseId,
  String? learningLanguage,
}) {
  if (courses.isEmpty) return null;
  String normalize(String? raw) {
    final value = (raw ?? '').trim().toLowerCase();
    const aliases = <String, String>{
      'en': 'english',
      'الإنجليزية': 'english',
      'zh': 'chinese',
      'الصينية': 'chinese',
      'es': 'spanish',
      'الإسبانية': 'spanish',
      'fr': 'french',
      'الفرنسية': 'french',
      'de': 'german',
      'الألمانية': 'german',
      'tr': 'turkish',
      'التركية': 'turkish',
      'ar': 'arabic',
      'العربية': 'arabic',
      'ja': 'japanese',
      'اليابانية': 'japanese',
      'ko': 'korean',
      'الكورية': 'korean',
    };
    return aliases[value] ?? value;
  }

  final language = normalize(learningLanguage);
  for (final course in courses) {
    if (course.id == courseId &&
        (language.isEmpty || normalize(course.language) == language)) {
      return course;
    }
  }
  if (language.isEmpty) return null;
  for (final course in courses) {
    if (normalize(course.language) == language) return course;
  }
  return null;
}

/// Resolve a usable course ID even if the course catalog cannot be fetched
/// (for example, a temporarily offline device with a saved learning course).
/// Never guess another language when the catalog IS available.
String? selectedContentCourseId(
  List<Course> courses, {
  String? courseId,
  String? learningLanguage,
}) {
  final selected = selectedContentCourse(
    courses,
    courseId: courseId,
    learningLanguage: learningLanguage,
  );
  if (selected != null) return selected.id;
  if (courses.isEmpty && courseId != null && courseId.trim().isNotEmpty) {
    return courseId.trim();
  }
  return null;
}
