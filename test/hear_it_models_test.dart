import 'package:daybook_app/features/hear_it/clip_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('toLangCode maps course language names and codes like the API', () {
    expect(toLangCode('Chinese'), 'zh');
    expect(toLangCode('Arabic'), 'ar');
    expect(toLangCode('es-MX'), 'es');
    expect(toLangCode(null), '');
  });

  test('ClipHit parses a search hit and a lesson clip snapshot', () {
    final hit = ClipHit.fromJson({
      'id': 5, 'start_ms': 1000, 'end_ms': 2500, 'text': '谢谢你', 'translation': 'thank you',
      'romanization': '', 'highlight': [[0, 2]],
      'video': {'id': 1, 'lang': 'zh', 'source': 'youtube', 'youtube_id': 'dQw4w9WgXcQ', 'title': 't'},
    });
    expect(hit.highlight.single, (start: 0, end: 2));
    expect(hit.romanization, isNull);
    expect(hit.video.isYouTube, isTrue);

    final snap = ClipHit.fromJson({
      'segment_id': 9, 'start_ms': 0, 'end_ms': 900, 'text': 'hola',
      'video': {'id': 2, 'source': 'upload', 'media_url': '/media/video/a.mp4'},
    });
    expect(snap.id, 9);
    expect(snap.video.isYouTube, isFalse);
  });
}
