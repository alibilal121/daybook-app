import 'package:shared_preferences/shared_preferences.dart';

/// Ported from `engine/tracks.js` — ambient playlist picker.
class Track {
  final String id;
  final String label;
  final String blurb;
  final String src;
  final String category;
  const Track({
    required this.id,
    required this.label,
    required this.blurb,
    required this.src,
    required this.category,
  });
}

const kTracks = <Track>[
  Track(id: 'study',  label: 'Study',  blurb: 'Warm ambient bed',          src: '/audio/study.mp3',  category: 'study'),
  Track(id: 'lofi',   label: 'Lo-fi',  blurb: 'Soft beats, low tempo',     src: '/audio/lofi.mp3',   category: 'lofi'),
  Track(id: 'piano',  label: 'Piano',  blurb: 'Solo piano, gentle',        src: '/audio/piano.mp3',  category: 'piano'),
  Track(id: 'nature', label: 'Nature', blurb: 'Rain, wind, distant birds', src: '/audio/nature.mp3', category: 'nature'),
  Track(id: 'piano-almost-bliss',           label: 'Almost Bliss',           blurb: 'Kevin MacLeod · CC-BY', src: '/audio/piano/Almost_Bliss.mp3',            category: 'piano'),
  Track(id: 'piano-deliberate-thought',     label: 'Deliberate Thought',     blurb: 'Kevin MacLeod · CC-BY', src: '/audio/piano/Deliberate_Thought.mp3',      category: 'piano'),
  Track(id: 'piano-meditation-impromptu-01',label: 'Meditation Impromptu 01',blurb: 'Kevin MacLeod · CC-BY', src: '/audio/piano/Meditation_Impromptu_01.mp3', category: 'piano'),
  Track(id: 'piano-windswept',              label: 'Windswept',              blurb: 'Kevin MacLeod · CC-BY', src: '/audio/piano/Windswept.mp3',               category: 'piano'),
  Track(id: 'piano-winter-chimes',          label: 'Winter Chimes',          blurb: 'Kevin MacLeod · CC-BY', src: '/audio/piano/Winter_Chimes.mp3',           category: 'piano'),
];

const kCategories = <({String id, String label})>[
  (id: 'study',  label: 'Study'),
  (id: 'lofi',   label: 'Lo-fi'),
  (id: 'piano',  label: 'Piano'),
  (id: 'nature', label: 'Nature'),
];

const kDefaultTrackId = 'study';
const _kTrackKey = 'adventure_sound_track';
const _kCategoryKey = 'adventure_sound_category';

Future<String> readStoredTrack([String fallback = kDefaultTrackId]) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_kTrackKey);
    if (v == null) return fallback;
    return kTracks.any((t) => t.id == v) ? v : fallback;
  } catch (_) {
    return fallback;
  }
}

Future<void> storeTrack(String id) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTrackKey, id);
  } catch (_) {}
}

Future<String> readStoredCategory([String fallback = 'study']) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_kCategoryKey);
    if (v == null) return fallback;
    return kCategories.any((c) => c.id == v) ? v : fallback;
  } catch (_) {
    return fallback;
  }
}

Future<void> storeCategory(String id) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCategoryKey, id);
  } catch (_) {}
}

Track trackById(String id) =>
    kTracks.firstWhere((t) => t.id == id, orElse: () => kTracks.first);

List<Track> tracksInCategory(String cat) =>
    kTracks.where((t) => t.category == cat).toList();
