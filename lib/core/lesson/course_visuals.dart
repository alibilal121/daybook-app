// Unit → picture scene. Same explicit mapping as the website's lib/courseVisuals.js:
// never guessed from a translated title.
const beginnerScenes = [
  'greetings', 'identity', 'family', 'routine', 'home', 'food', 'city', 'shopping', 'leisure', 'health', 'travel', 'review',
];
const _prefixes = ['spa-a1', 'tur-a1', 'fra-a1', 'deu-a1', 'ara-a1', 'jpn-n5', 'kor-t1'];
const _english = ['greetings', 'family', 'routine', 'home', 'food', 'shopping', 'city', 'study', 'communication', 'review'];
const _chinese = ['greetings', 'identity', 'study', 'numbers', 'family', 'routine', 'food', 'city', 'travel', 'weather', 'leisure'];

String _two(int n) => n.toString().padLeft(2, '0');

final Map<String, String> _scenes = () {
  final m = <String, String>{};
  for (final p in _prefixes) {
    for (var i = 0; i < beginnerScenes.length; i++) {
      m['$p-u${_two(i + 1)}'] = beginnerScenes[i];
    }
  }
  for (var i = 0; i < _english.length; i++) {
    m['eng-a1-u${_two(i + 1)}'] = _english[i];
  }
  for (var i = 0; i < _chinese.length; i++) {
    m['hsk1-u${_two(i + 1)}'] = _chinese[i];
  }
  return m;
}();

/// Scene name for a unit id, or null when the unit has no picture.
String? unitScene(String? unitId) => unitId == null ? null : _scenes[unitId];
