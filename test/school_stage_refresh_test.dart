import 'dart:async';

import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/api/api_exception.dart';
import 'package:daybook_app/core/network/connectivity_service.dart';
import 'package:daybook_app/features/school/providers/school_provider.dart';
import 'package:daybook_app/features/school/services/school_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class OfflineHint extends ChangeNotifier implements ConnectivityService {
  @override
  bool get isOnline => false;
  @override
  Future<void> checkNow() async {}
}

class SchoolTestApi implements ApiClient {
  String grade = 'grade-12';
  String? branch = 'science';
  final gets = <String>[];
  final enrollments = <Map<String, dynamic>>[];
  Future<Response> Function(String)? interceptGet;
  bool failEnroll = false;
  bool failSubjects = false;

  Response reply(Object? data) => Response(
      requestOptions: RequestOptions(path: ''), data: data, statusCode: 200);

  @override
  Future<Response> get(String path, {Map<String, dynamic>? queryParams}) async {
    gets.add(path);
    if (interceptGet != null) return interceptGet!(path);
    if (path == '/school/me/curriculum') {
      return reply({'grade_id': grade, 'branch_id': branch});
    }
    if (path.contains('/subjects?')) {
      if (failSubjects) throw ApiException('Network error');
      return reply([
        {
          'id': 'sub-islamic',
          'name': grade,
          'lesson_count': grade == 'grade-12' ? 4 : 7
        }
      ]);
    }
    if (path == '/school/review/count') return reply({'due': 0});
    throw StateError('Unexpected GET $path');
  }

  @override
  Future<Response> post(String path, {dynamic data}) async {
    expect(path, '/school/me/enroll');
    if (failEnroll) throw ApiException('Save failed', statusCode: 500);
    final body = Map<String, dynamic>.from(data as Map);
    enrollments.add(body);
    grade = body['grade_id'] as String;
    branch = body['branch_id'] as String?;
    return reply({'grade_id': grade, 'branch_id': branch});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('stage change updates books and counts despite an offline hint',
      () async {
    final api = SchoolTestApi();
    final school = SchoolProvider(api, OfflineHint());
    addTearDown(school.dispose);
    await school.load(lang: 'ar');
    expect(school.subjects.single.lessonCount, 4);
    await school.enroll('grade-1', lang: 'ar');
    expect(api.enrollments.single, {'grade_id': 'grade-1'});
    expect(school.curriculum!['grade_id'], 'grade-1');
    expect(school.subjects.single.name, 'grade-1');
    expect(school.subjects.single.lessonCount, 7);
    expect(api.gets, contains('/school/grades/grade-1/subjects?lang=ar'));
    expect(school.error, isNull);
  });

  test('branch change saves the final branch and refreshes subjects', () async {
    final api = SchoolTestApi();
    final school = SchoolProvider(api, OfflineHint());
    addTearDown(school.dispose);
    await school.enroll('grade-12', branchId: 'literary', lang: 'ar');
    expect(api.enrollments.single,
        {'grade_id': 'grade-12', 'branch_id': 'literary'});
    expect(school.curriculum!['branch_id'], 'literary');
    expect(school.subjects.single.lessonCount, 4);
  });

  test('slow old-stage response cannot overwrite the new stage', () async {
    final api = SchoolTestApi();
    final school = SchoolProvider(api, OfflineHint());
    addTearDown(school.dispose);
    final oldSubjects = Completer<Response>();
    final requested = Completer<void>();
    api.interceptGet = (path) async {
      if (path == '/school/me/curriculum') {
        return api.reply({'grade_id': api.grade, 'branch_id': api.branch});
      }
      if (path.contains('grade-12/subjects')) {
        if (!requested.isCompleted) requested.complete();
        return oldSubjects.future;
      }
      if (path.contains('grade-1/subjects')) {
        return api.reply([
          {'id': 'new', 'name': 'New grade', 'lesson_count': 7}
        ]);
      }
      return api.reply({'due': 0});
    };
    final oldLoad = school.load(lang: 'ar');
    await requested.future;
    await school.enroll('grade-1', lang: 'ar');
    oldSubjects.complete(api.reply([
      {'id': 'old', 'name': 'Old grade', 'lesson_count': 0}
    ]));
    await oldLoad;
    expect(school.curriculum!['grade_id'], 'grade-1');
    expect(school.subjects.single.id, 'new');
    expect(school.loading, isFalse);
  });

  test('failed refresh after saving stage does not show old books', () async {
    final api = SchoolTestApi();
    final school = SchoolProvider(api, OfflineHint());
    addTearDown(school.dispose);
    await school.load();
    api.failSubjects = true;
    await school.enroll('grade-1');
    expect(school.subjects, isEmpty);
    expect(school.error, isNotNull);
    expect(school.loading, isFalse);
    expect(api.grade, 'grade-1');
  });

  test('failed enrollment preserves the current school selection', () async {
    final api = SchoolTestApi();
    final school = SchoolProvider(api, OfflineHint());
    addTearDown(school.dispose);
    await school.load();
    api.failEnroll = true;
    await expectLater(school.enroll('grade-1'), throwsA(isA<ApiException>()));
    expect(school.curriculum!['grade_id'], 'grade-12');
    expect(school.subjects.single.lessonCount, 4);
  });

  test('catalog cache keys distinguish grades, subjects and branches', () {
    expect(schoolCatalogScope('grade-1', subjectId: 'sub-islamic'),
        isNot(schoolCatalogScope('grade-12', subjectId: 'sub-islamic')));
    expect(schoolCatalogScope('grade-12', branchId: 'science'),
        isNot(schoolCatalogScope('grade-12', branchId: 'literary')));
    expect(schoolCatalogScope('grade-12', subjectId: 'sub-islamic'),
        isNot('sub-islamic'));
  });

  test('live zero is respected and never replaced by a cached count', () async {
    var readCache = false;
    final result = await fetchSchoolCatalogWithOfflineFallback<int>(
      fetchLive: () async => [0],
      readCached: () async {
        readCache = true;
        return [4];
      },
    );
    expect(result, [0]);
    expect(readCache, isFalse);
  });

  test('catalog fallback is limited to transient failures', () async {
    for (final code in [401, 403, 404]) {
      var readCache = false;
      await expectLater(
          fetchSchoolCatalogWithOfflineFallback<int>(
            fetchLive: () async =>
                throw ApiException('Denied', statusCode: code),
            readCached: () async {
              readCache = true;
              return [4];
            },
          ),
          throwsA(isA<ApiException>()));
      expect(readCache, isFalse);
    }
    expect(
        await fetchSchoolCatalogWithOfflineFallback<int>(
          fetchLive: () async => throw ApiException('Network error'),
          readCached: () async => [4],
        ),
        [4]);
  });

  test('stage change disables cached fallback even on network failure',
      () async {
    var readCache = false;
    await expectLater(
        fetchSchoolCatalogWithOfflineFallback<int>(
          allowCached: false,
          fetchLive: () async => throw ApiException('Network error'),
          readCached: () async {
            readCache = true;
            return [0];
          },
        ),
        throwsA(isA<ApiException>()));
    expect(readCache, isFalse);
  });
}
