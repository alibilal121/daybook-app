import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/features/school/models/school_models.dart';

void main() {
  test('a published coming-soon lesson is not playable in Flutter', () {
    final lesson = SchoolLessonDetail.fromJson({
      'id': 'lesson-g12-islamic-1-1-02',
      'title_ar': 'قصة أصحاب الكهف',
      'status': 'published',
      'content_json_published': jsonEncode({
        'version': 1,
        'is_placeholder': true,
        'blocks': [],
        'layout': {'html': '<p>قريبًا</p>', 'css': ''},
      }),
      'items': [],
    });
    expect(lesson.notPublished, isTrue);
  });

  test('the authored published lesson stays playable', () {
    final lesson = SchoolLessonDetail.fromJson({
      'id': 'lesson-g12-islamic-1-1-01',
      'title_ar': 'آيات الحفظ من سورة البقرة',
      'status': 'published',
      'content_json_published': jsonEncode({
        'version': 1,
        'blocks': [
          {'id': 'audio-153', 'type': 'custom.audio', 'props': {'url': 'https://example.org/recitation.mp3'}},
        ],
        'layout': {'html': '<p>نص الدرس</p>', 'css': 'p { color: green; }'},
      }),
      'items': [],
    });
    expect(lesson.notPublished, isFalse);
    expect(lesson.hasLayout, isTrue);
    expect(lesson.blocks, hasLength(1));
  });

  test('unpublished school lesson remains unavailable', () {
    final lesson = SchoolLessonDetail.fromJson({
      'id': 'draft-lesson',
      'status': 'draft',
      'content_json_published': jsonEncode({'blocks': []}),
      'items': [],
    });
    expect(lesson.notPublished, isTrue);
  });
}
