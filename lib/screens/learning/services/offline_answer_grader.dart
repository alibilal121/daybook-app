/// Offline interpretation of the language learning API's answerGrader rules.
/// Only presentation feedback is decided locally; the queued answer is sent
/// to the server for authoritative grading when connectivity returns.
String _base(String value) => value
    .replaceAll(RegExp(r'[‘’ʼ`´]'), "'")
    .replaceAll(RegExp(r'[“”]'), '"')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim()
    .toLowerCase();

String _stripEnd(String value) =>
    value.replaceFirst(RegExp(r'[.!?。！？]+$'), '').trim();

String _squash(String value) =>
    _base(value).replaceAll(RegExp(r'''[\s.,!?;:'"。，！？；：、]'''), '');

bool gradeOfflineAnswer({
  required String answer,
  required String correctAnswer,
  required String type,
  Map<String, dynamic> metadata = const {},
}) {
  final answers = <String>[correctAnswer];
  final accepted = metadata['accepted'];
  if (accepted is List) answers.addAll(accepted.map((v) => v.toString()));
  if (answers.contains(answer)) return true;
  if (type.toLowerCase() == 'word-order') {
    final given = _squash(answer);
    return given.isNotEmpty &&
        answers.any((candidate) => _squash(candidate) == given);
  }
  final given = _stripEnd(_base(answer));
  return given.isNotEmpty &&
      answers.any((candidate) => _stripEnd(_base(candidate)) == given);
}
