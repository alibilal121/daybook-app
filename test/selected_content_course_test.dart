import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/learning/selected_content_course.dart';
import 'package:daybook_app/models/course.dart';
import 'package:daybook_app/providers/content_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Course course(String id, String language) => Course(
      id: id,
      language: language,
      name: language,
      description: '',
      icon: 'book',
      level: 'Beginner',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('saved Chinese learning language never uses stale English path', () {
    final list = [
      course('english-basics', 'English'),
      course('chinese-basics', 'Chinese'),
    ];
    expect(
      selectedContentCourse(
        list,
        courseId: 'english-basics',
        learningLanguage: 'Chinese',
      )?.id,
      'chinese-basics',
    );
    expect(
      selectedContentCourse(
        list,
        courseId: 'chinese-basics',
        learningLanguage: 'zh',
      )?.id,
      'chinese-basics',
    );
  });

  test('saved course remains first choice and no language gives no guess', () {
    final list = [
      course('english-basics', 'English'),
      course('chinese-basics', 'Chinese'),
    ];
    expect(
      selectedContentCourse(list,
              courseId: 'english-basics', learningLanguage: 'English')
          ?.id,
      'english-basics',
    );
    expect(selectedContentCourse(list)?.id, isNull);
    expect(
      selectedContentCourse(list, learningLanguage: 'German')?.id,
      isNull,
    );
  });

  test(
      'keeps a saved learning course only while the course catalog is unavailable',
      () {
    expect(
        selectedContentCourseId([],
            courseId: 'chinese-basics', learningLanguage: 'Chinese'),
        'chinese-basics');
    expect(selectedContentCourseId([], learningLanguage: 'Chinese'), isNull);
    final knownCourses = [course('english-basics', 'English')];
    expect(
        selectedContentCourseId(knownCourses,
            courseId: 'chinese-basics', learningLanguage: 'Chinese'),
        isNull);
  });

  test('stories request explicitly targets selected course and interface lang',
      () async {
    SharedPreferences.setMockInitialValues({
      'ui_locale_code': 'ar',
      'learning_course_id': 'english-basics',
      'learning_lang': 'English',
    });
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs);
    String? calledCourse;
    String? calledLang;
    String? sentHeader;
    api.dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        calledCourse = options.queryParameters['courseId']?.toString();
        calledLang = options.queryParameters['lang']?.toString();
        sentHeader = options.headers['x-learning-course']?.toString();
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: [
            {
              'id': 'story-1',
              'course_id': 'english-basics',
              'title': 'The Adventure',
              'title_ar': 'المغامرة',
              'available': true,
              'xp_reward': 40,
            }
          ],
        ));
      },
    ));
    final content = ContentProvider(api);
    await content.loadStories('english-basics');
    expect(calledCourse, 'english-basics');
    expect(calledLang, 'ar');
    expect(sentHeader, 'english-basics');
    expect(
        content.storiesFor('english-basics').single.titleFor(true), 'المغامرة');
    expect(content.storiesFailed('english-basics'), false);
  });

  test('roleplay and stories share the same persisted learning course header',
      () async {
    SharedPreferences.setMockInitialValues({
      'ui_locale_code': 'ar',
      'learning_course_id': 'chinese-basics',
    });
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs);
    final headers = <String>[];
    api.dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      headers.add(options.headers['x-learning-course']?.toString() ?? '');
      handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: []));
    }));
    final res = await api.get('/learning/roleplay/scenarios',
        queryParams: {'course_id': 'chinese-basics'});
    expect(res.data, isEmpty);
    await api
        .get('/learning/stories', queryParams: {'courseId': 'chinese-basics'});
    expect(headers, ['chinese-basics', 'chinese-basics']);
  });
}
