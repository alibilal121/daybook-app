import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/core/api/api_exception.dart';
import 'package:daybook_app/features/school/models/school_models.dart';
import 'package:daybook_app/features/school/services/school_repository.dart';

Map<String, dynamic> lessonJson(String id) => {
      'id': id,
      'status': 'published',
      'title_ar': 'الدرس',
      'content_json_published': jsonEncode({
        'blocks': [],
        'layout': {'html': '<p>درس</p>', 'css': ''},
      }),
      'items': [],
    };

void main() {
  test('always attempts live fetch even when an authorized cached copy exists',
      () async {
    var fetches = 0;
    var cacheReads = 0;
    final result = await fetchSchoolLessonWithOfflineFallback(
      fetchLive: () async {
        fetches++;
        return lessonJson('fresh');
      },
      authorizedOfflineFallback: () {
        cacheReads++;
        return SchoolLessonDetail.fromJson(lessonJson('old'));
      },
    );
    expect(fetches, 1);
    expect(cacheReads, 0);
    expect(result.id, 'fresh');
  });

  test('server daily-limit rejection must not fall back to cached lesson',
      () async {
    var usedCache = false;
    await expectLater(
      fetchSchoolLessonWithOfflineFallback(
        fetchLive: () async => throw ApiException('Daily limit',
            statusCode: 403, code: 'DAILY_LESSON_LIMIT'),
        authorizedOfflineFallback: () {
          usedCache = true;
          return SchoolLessonDetail.fromJson(lessonJson('old'));
        },
      ),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'DAILY_LESSON_LIMIT')),
    );
    expect(usedCache, isFalse);
  });

  test('genuine network failure permits already-authorized offline copy',
      () async {
    final result = await fetchSchoolLessonWithOfflineFallback(
      fetchLive: () async => throw ApiException('Network error'),
      authorizedOfflineFallback: () =>
          SchoolLessonDetail.fromJson(lessonJson('authorized-offline')),
    );
    expect(result.id, 'authorized-offline');
  });

  test('network failure without offline entitlement reports real error',
      () async {
    await expectLater(
      fetchSchoolLessonWithOfflineFallback(
        fetchLive: () async => throw ApiException('Network error'),
      ),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', 'Network error')),
    );
  });

  test('invalid server data must not use a stale offline copy', () async {
    var usedCache = false;
    await expectLater(
      fetchSchoolLessonWithOfflineFallback(
        fetchLive: () async => {
          'content_json_published': jsonEncode({
            'blocks': [42]
          }),
          'items': [],
        },
        authorizedOfflineFallback: () {
          usedCache = true;
          return SchoolLessonDetail.fromJson(lessonJson('old'));
        },
      ),
      throwsA(isA<TypeError>()),
    );
    expect(usedCache, isFalse);
  });
}
