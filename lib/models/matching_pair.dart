/// Pair identity belongs to the original exercise, never its shuffled position.
class MatchingPair {
  const MatchingPair(
      {required this.id, required this.left, required this.right});

  final int id;
  final String left;
  final String right;

  static List<MatchingPair> fromOptions(List<String> options) {
    return [
      for (var i = 0; i + 1 < options.length; i += 2)
        MatchingPair(id: i ~/ 2, left: options[i], right: options[i + 1]),
    ];
  }
}
