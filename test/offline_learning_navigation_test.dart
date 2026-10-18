import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/api/api_exception.dart';
import 'package:daybook_app/core/auth/session_token_store.dart';
import 'package:daybook_app/core/cache/account_snapshot_cache.dart';
import 'package:daybook_app/core/db/offline_local_db.dart';
import 'package:daybook_app/core/network/connectivity_service.dart';
import 'package:daybook_app/core/network/offline_read.dart';
import 'package:daybook_app/features/school/providers/school_provider.dart';
import 'package:daybook_app/features/school/screens/school_home_screen.dart';
import 'package:daybook_app/features/school/services/school_api.dart';
import 'package:daybook_app/features/school/services/lesson_download_manager.dart';
import 'package:daybook_app/features/school/services/school_offline_access.dart';
import 'package:daybook_app/features/school/services/school_repository.dart';
import 'package:daybook_app/providers/learning_provider.dart';
import 'package:daybook_app/screens/learning/services/learning_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'helpers/ui_test_locale.dart';

class Reachability extends ChangeNotifier implements ConnectivityService {
  bool online = false;
  @override
  bool get isOnline => online;
  @override
  Future<void> checkNow() async {}
}

class OfflineFixtureApi extends ApiClient {
  OfflineFixtureApi(super.prefs);
  bool disconnected = false;
  int? rejection;
  final calls = <String>[];
  @override
  Future<Response> get(String path, {Map<String, dynamic>? queryParams}) async {
    calls.add(path);
    if (disconnected) return Completer<Response>().future;
    if (rejection != null) throw ApiException('Denied', statusCode: rejection);
    final course = {
      'id': 'english-a1',
      'language': 'English',
      'name': 'English A1',
      'description': '',
      'icon': 'book',
      'level': 'A1'
    };
    Object? data;
    if (path == '/school/offline-access') {
      data = {
        'can_download': true,
        'offline_valid_until': DateTime.now()
            .toUtc()
            .add(const Duration(days: 2))
            .toIso8601String()
      };
    } else if (path == '/school/lessons/legacy?lang=ar') {
      data = {
        'id': 'legacy',
        'title': 'Legacy questions',
        'status': 'published',
        'content_json': {'blocks': []},
        'items': [
          {
            'id': 'old-question',
            'template_code': 'mcq',
            'payload': {'question': 'Cell?'}
          }
        ]
      };
    } else if (path == '/school/me/curriculum') {
      data = {'grade_id': 'grade-12', 'branch_id': 'science'};
    } else if (path.contains('/subjects?')) {
      data = [
        {'id': 'biology', 'name': 'Biology', 'lesson_count': 1}
      ];
    } else if (path.contains('/tree?')) {
      data = [
        {
          'id': 'term-1',
          'name': 'Term 1',
          'direct_lessons': [
            {'id': 'biology-1', 'title': 'Cells', 'code': '1'}
          ],
          'units': []
        }
      ];
    } else if (path == '/school/lessons/biology-1/block-answers') {
      data = [
        {
          'block_id': 'q1',
          'is_correct': true,
          'answer_json': {'answer': 'A'}
        }
      ];
    } else if (path == '/learning/courses') {
      data = [course];
    } else if (path == '/learning/courses/english-a1') {
      data = course;
    } else if (path == '/learning/courses/english-a1/units') {
      data = [
        {'id': 'english-unit-1', 'course_id': 'english-a1', 'title': 'Unit 1'}
      ];
    } else if (path == '/learning/units/english-unit-1/lessons') {
      data = [
        {
          'id': 'english-lesson-1',
          'unit_id': 'english-unit-1',
          'title': 'Hello'
        }
      ];
    } else if (path == '/learning/progress') {
      data = {
        'user_id': 42,
        'course_id': 'english-a1',
        'completed_lessons': ['previous-lesson'],
        'completed_units': [],
        'hearts': 8,
        'hearts_max': 10
      };
    } else {
      throw StateError('Unexpected request: $path');
    }
    return Response(
        requestOptions: RequestOptions(path: path),
        data: data,
        statusCode: 200);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late Directory temp;
  late OfflineLocalDb db;
  late SharedPreferences prefs;
  late OfflineFixtureApi api;
  late Reachability connectivity;
  const secure = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('erydu-offline-navigation-');
    await databaseFactoryFfi.setDatabasesPath(temp.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secure, (_) async => null);
    db = await SchoolOfflineDb.instance();
  });
  setUp(() async {
    await db.clearAll();
    SharedPreferences.setMockInitialValues({
      'user': '{"id":42}',
      'ui_locale_code': 'ar',
      'learning_lang': 'English',
      'learning_course_id': 'english-a1',
      'learning_course_for_English': 'english-a1'
    });
    prefs = await SharedPreferences.getInstance();
    await SessionTokenStore.instance.initialize(prefs);
    await SessionTokenStore.instance.save('offline-test-session');
    api = OfflineFixtureApi(prefs);
    connectivity = Reachability();
  });
  tearDownAll(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  test(
      'cold school restart restores curriculum and direct lessons without HTTP',
      () async {
    final initial = SchoolProvider(api, connectivity);
    await initial.load(lang: 'ar');
    final repo = SchoolRepository(SchoolApi(api), connectivity);
    await repo.subjectTree('grade-12', 'biology', 'ar');
    initial.dispose();
    api.disconnected = true;
    api.calls.clear();
    final restarted = SchoolProvider(api, connectivity);
    addTearDown(restarted.dispose);
    await restarted.load(lang: 'ar').timeout(const Duration(seconds: 1));
    expect(restarted.error, isNull);
    expect(restarted.curriculum!['grade_id'], 'grade-12');
    expect(restarted.subjects.single.id, 'biology');
    final tree = await restarted
        .loadSubjectTree('grade-12', 'biology', 'ar')
        .timeout(const Duration(seconds: 1));
    expect(tree.single.units.single.lessons.single.id, 'biology-1');
    expect(api.calls, isEmpty);
  });

  test('downloaded school content and queued answers load with no HTTP',
      () async {
    await SchoolOfflineAccess.update({
      'can_download': true,
      'offline_valid_until':
          DateTime.now().toUtc().add(const Duration(days: 2)).toIso8601String()
    });
    await db.upsertDownload({
      'lesson_id': 'biology-1',
      'lang': 'ar',
      'status': 'complete',
      'title': 'Cells',
      'content_json': jsonEncode({
        'blocks': [
          {
            'id': 'q1',
            'type': 'custom.quiz',
            'props': {'question': 'Cell?'}
          }
        ]
      }),
      'requested_at': DateTime.now().toIso8601String()
    });
    final school = SchoolProvider(api, connectivity);
    addTearDown(school.dispose);
    connectivity.online = true;
    await school.getBlockAnswers('biology-1');
    connectivity.online = false;
    await school.saveBlockAnswer('biology-1', 'q1',
        isCorrect: false, answerJson: {'answer': 'B'});
    api.disconnected = true;
    api.calls.clear();
    final lesson = await school
        .loadLesson('biology-1', 'ar')
        .timeout(const Duration(seconds: 1));
    final answers = await school
        .getBlockAnswers('biology-1')
        .timeout(const Duration(seconds: 1));
    expect(lesson.title, 'Cells');
    expect(lesson.blocks.single.id, 'q1');
    expect(answers.single['answer_json'], {'answer': 'B'});
    expect(api.calls, isEmpty);
  });

  test('expired offline lease is explicit and never exposes downloaded content',
      () async {
    await db.upsertDownload({
      'lesson_id': 'biology-1',
      'lang': 'ar',
      'status': 'complete',
      'title': 'Cells',
      'content_json': '{"blocks":[]}',
      'requested_at': '2026-10-18'
    });
    api.disconnected = true;
    api.calls.clear();
    final repo = SchoolRepository(SchoolApi(api), connectivity);
    await expectLater(
        repo.getLesson('biology-1', 'ar'),
        throwsA(isA<ApiException>()
            .having((e) => e.code, 'code', 'OFFLINE_ACCESS_EXPIRED')));
    expect(api.calls, isEmpty);
  });

  test(
      'language catalog, header, units and lessons survive a cold disconnected restart',
      () async {
    final repository = LearningRepository(api, connectivity);
    await repository.getCourses();
    await repository.getCourse('english-a1');
    await repository.getUnits('english-a1');
    await repository.getLessons('english-unit-1');
    api.disconnected = true;
    api.calls.clear();
    final restarted = LearningRepository(api, connectivity);
    expect(
        (await restarted.getCourses().timeout(const Duration(seconds: 1)))
            .single
            .id,
        'english-a1');
    expect(
        (await restarted
            .getCourse('english-a1')
            .timeout(const Duration(seconds: 1)))['name'],
        'English A1');
    expect(
        (await restarted
                .getUnits('english-a1')
                .timeout(const Duration(seconds: 1)))
            .single
            .id,
        'english-unit-1');
    expect(
        (await restarted
                .getLessons('english-unit-1')
                .timeout(const Duration(seconds: 1)))
            .single
            .id,
        'english-lesson-1');
    expect(api.calls, isEmpty);
  });

  test(
      'saved language and progress restore without enrollment or progress requests',
      () async {
    final learning = LearningProvider(api, connectivity);
    addTearDown(learning.dispose);
    connectivity.online = true;
    await learning.loadProgress();
    connectivity.online = false;
    api.disconnected = true;
    api.calls.clear();
    final restarted = LearningProvider(api, connectivity);
    addTearDown(restarted.dispose);
    await restarted.hydratePersistedChoice();
    await restarted.loadProgress();
    expect(restarted.learningCourseId, 'english-a1');
    expect(restarted.isLessonCompleted('previous-lesson'), true);
    expect(restarted.progress!.heartsMax, 10);
    expect(api.calls, isEmpty);
  });

  test('school downloader preserves old questions for offline opening',
      () async {
    connectivity.online = true;
    final manager = LessonDownloadManager(SchoolApi(api), connectivity);
    final finished = Completer<void>();
    manager.addListener(() {
      if (manager.progressOf('legacy', lang: 'ar').status ==
              LessonDlStatus.complete &&
          !finished.isCompleted) {
        finished.complete();
      }
    });
    await manager.enqueueLesson('legacy', lang: 'ar');
    await finished.future.timeout(const Duration(seconds: 2));
    connectivity.online = false;
    api.disconnected = true;
    api.calls.clear();
    final lesson = await SchoolRepository(SchoolApi(api), connectivity)
        .getLesson('legacy', 'ar');
    expect(lesson.items.single.id, 'old-question');
    expect(api.calls, isEmpty);
    manager.dispose();
  });

  test('school manifest does not claim a missing media file is downloaded',
      () async {
    await db.upsertDownload({
      'lesson_id': 'missing',
      'lang': 'ar',
      'status': 'complete',
      'content_json': '{"blocks":[]}',
      'requested_at': '2026-10-18'
    });
    await db.upsertMediaFile({
      'lesson_id': 'missing',
      'media_type': 'image',
      'remote_url': 'https://example.com/missing.png',
      'local_path': '${temp.path}/does-not-exist.png',
      'status': 'complete',
      'is_youtube': 0,
      'updated_at': '2026-10-18'
    });
    final manager = LessonDownloadManager(SchoolApi(api), connectivity);
    final checked = Completer<void>();
    manager.addListener(() {
      if (manager.progressOf('missing', lang: 'ar').status ==
              LessonDlStatus.failed &&
          !checked.isCompleted) {
        checked.complete();
      }
    });
    await checked.future.timeout(const Duration(seconds: 2));
    expect((await db.getDownload('missing', lang: 'ar'))!['status'], 'failed');
    expect(api.calls, isEmpty);
    manager.dispose();
  });

  test(
      'private snapshots are isolated by account and reject late old-session writes',
      () async {
    await AccountSnapshotCache.write('sample', {'grade': '12'},
        expectedToken: 'offline-test-session');
    await prefs.setString('user', '{"id":43}');
    await SessionTokenStore.instance.save('other-session');
    expect(await AccountSnapshotCache.read('sample'), isNull);
    await AccountSnapshotCache.write('late', {'grade': '12'},
        expectedToken: 'offline-test-session');
    expect(await AccountSnapshotCache.read('late'), isNull);
  });

  test('HTTP denials are not hidden by cached navigation data', () async {
    final repo = LearningRepository(api, connectivity);
    await repo.getCourses();
    connectivity.online = true;
    api.rejection = 403;
    await expectLater(repo.getCourses(), throwsA(isA<ApiException>()));
  });

  test('cached offline reads do not start a never-ending live request',
      () async {
    var requested = false;
    expect(
        await readWithOfflineFallback<int>(
            preferCache: true,
            readCached: () async => 7,
            fetchLive: () {
              requested = true;
              return Completer<int>().future;
            }),
        7);
    expect(requested, false);
  });

  testWidgets(
      'school downloads stay reachable while the curriculum request hangs',
      (tester) async {
    api.disconnected = true;
    final school = SchoolProvider(api, connectivity);
    addTearDown(school.dispose);
    var opened = false;
    await tester.pumpWidget(withUiLocale(
        ChangeNotifierProvider<SchoolProvider>.value(
            value: school,
            child: MaterialApp(
                home: const Scaffold(body: SchoolHomeScreen()),
                routes: {
                  '/school/downloads': (_) {
                    opened = true;
                    return const Scaffold(body: Text('Offline library'));
                  }
                }))));
    await tester.pump();
    await tester.tap(find.text('Downloads'));
    await tester.pumpAndSettle();
    expect(opened, true);
    expect(find.text('Offline library'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  });
}
