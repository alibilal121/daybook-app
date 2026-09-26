/// Data classes for the "Hear it" real-speech clip library
/// (API: GET /clips/search, /clips/segments/:id). Mirrors React lib/clips.js.
class ClipVideo {
  const ClipVideo({
    required this.id,
    required this.lang,
    required this.source,
    this.youtubeId,
    this.mediaUrl,
    this.title = '',
    this.speaker,
    this.accent,
  });

  factory ClipVideo.fromJson(Map<String, dynamic> j) => ClipVideo(
        id: (j['id'] as num?)?.toInt() ?? 0,
        lang: j['lang']?.toString() ?? '',
        source: j['source']?.toString() ?? 'youtube',
        youtubeId: j['youtube_id']?.toString(),
        mediaUrl: j['media_url']?.toString(),
        title: j['title']?.toString() ?? '',
        speaker: j['speaker']?.toString(),
        accent: j['accent']?.toString(),
      );

  final int id;
  final String lang;
  final String source; // 'youtube' | 'upload'
  final String? youtubeId;
  final String? mediaUrl;
  final String title;
  final String? speaker;
  final String? accent;

  bool get isYouTube => source == 'youtube';
}

class ClipHit {
  const ClipHit({
    required this.id,
    required this.startMs,
    required this.endMs,
    required this.text,
    required this.video,
    this.translation,
    this.romanization,
    this.highlight = const [],
  });

  factory ClipHit.fromJson(Map<String, dynamic> j) => ClipHit(
        id: (j['id'] as num?)?.toInt() ?? (j['segment_id'] as num?)?.toInt() ?? 0,
        startMs: (j['start_ms'] as num?)?.toInt() ?? 0,
        endMs: (j['end_ms'] as num?)?.toInt() ?? 0,
        text: j['text']?.toString() ?? '',
        translation: _nonEmpty(j['translation']),
        romanization: _nonEmpty(j['romanization']),
        highlight: ((j['highlight'] as List?) ?? const [])
            .whereType<List>()
            .where((r) => r.length == 2)
            .map((r) => (start: (r[0] as num).toInt(), end: (r[1] as num).toInt()))
            .toList(),
        video: ClipVideo.fromJson(Map<String, dynamic>.from(j['video'] as Map? ?? const {})),
      );

  final int id;
  final int startMs;
  final int endMs;
  final String text;
  final String? translation;
  final String? romanization;
  final List<({int start, int end})> highlight;
  final ClipVideo video;
}

class ClipSearchResult {
  const ClipSearchResult({required this.total, required this.items, this.nextOffset});

  factory ClipSearchResult.fromJson(Map<String, dynamic> j) => ClipSearchResult(
        total: (j['total'] as num?)?.toInt() ?? 0,
        items: ((j['items'] as List?) ?? const [])
            .map((e) => ClipHit.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        nextOffset: (j['next_offset'] as num?)?.toInt(),
      );

  final int total;
  final List<ClipHit> items;
  final int? nextOffset;
}

String? _nonEmpty(Object? v) {
  final s = v?.toString();
  return (s == null || s.isEmpty) ? null : s;
}

const rtlLangs = {'ar', 'fa', 'ur', 'he', 'ku'};

const _nameToCode = {
  'chinese': 'zh', 'mandarin': 'zh', 'japanese': 'ja', 'korean': 'ko', 'thai': 'th',
  'vietnamese': 'vi', 'arabic': 'ar', 'persian': 'fa', 'farsi': 'fa', 'urdu': 'ur',
  'hebrew': 'he', 'kurdish': 'ku', 'english': 'en', 'spanish': 'es', 'french': 'fr',
  'german': 'de', 'italian': 'it', 'portuguese': 'pt', 'russian': 'ru', 'turkish': 'tr',
  'dutch': 'nl', 'polish': 'pl', 'greek': 'el', 'hindi': 'hi', 'indonesian': 'id',
  'ukrainian': 'uk',
};

/// Course language name or code ("Chinese", "zh-CN") → "zh". Mirrors the API.
String toLangCode(String? input) {
  if (input == null || input.trim().isEmpty) return '';
  final s = input.trim().toLowerCase();
  final named = _nameToCode[s];
  if (named != null) return named;
  final primary = s.split(RegExp(r'[-_]')).first;
  return RegExp(r'^[a-z]{2,3}$').hasMatch(primary) ? primary : '';
}

const languageNames = {
  'zh': '中文', 'ar': 'العربية', 'en': 'English', 'es': 'Español', 'tr': 'Türkçe',
  'fr': 'Français', 'de': 'Deutsch', 'it': 'Italiano', 'pt': 'Português', 'ru': 'Русский',
  'ja': '日本語', 'ko': '한국어', 'fa': 'فارسی', 'ku': 'Kurdî', 'ur': 'اردو', 'hi': 'हिन्दी',
  'he': 'עברית', 'nl': 'Nederlands', 'el': 'Ελληνικά', 'id': 'Bahasa Indonesia', 'th': 'ไทย',
  'vi': 'Tiếng Việt', 'pl': 'Polski', 'uk': 'Українська',
};
