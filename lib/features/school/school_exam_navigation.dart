/// Exam routes that may retain the authenticated website session in-app.
abstract final class SchoolExamNavigation {
  static bool allows(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'erydu.com' ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty) {
      return false;
    }
    final path = uri.path;
    return path == '/school/exam-history' ||
        path == '/school/mock-exams' ||
        RegExp(r'^/school/mock-exams/[^/]+/(runner|result)$').hasMatch(path);
  }

  static bool allowsReview(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'erydu.com' ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty) {
      return false;
    }
    return uri.path == '/school/review' ||
        RegExp(r'^/school/lessons/[^/]+$').hasMatch(uri.path);
  }

  static bool isRunner(String url) =>
      allows(url) && Uri.parse(url).path.endsWith('/runner');
}
