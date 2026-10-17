import 'dart:convert';
import 'dart:typed_data';
import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/models/course.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CatalogAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final data = [
      {
        'id': 'english-essentials',
        'language': 'English',
        'name': 'English',
        'units_count': 11
      },
      {'id': 'school', 'language': 'Multi', 'name': 'School Curriculum'},
      {'id': 'chinese-basics', 'language': 'Chinese', 'name': 'Chinese'},
    ];
    return ResponseBody.fromString(jsonEncode(data), 200, headers: {
      'content-type': ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('all language-catalog reads exclude the reserved school gateway',
      () async {
    SharedPreferences.setMockInitialValues({});
    final api = ApiClient(await SharedPreferences.getInstance());
    api.dio.httpClientAdapter = _CatalogAdapter();
    for (final path in ['/learning/courses', '/learning/courses/']) {
      final result = await api.get(path, queryParams: {'lang': 'ar'});
      expect((result.data as List).map((row) => row['id']).toList(),
          ['english-essentials', 'chinese-basics']);
      expect((result.data as List).first['units_count'], 11);
    }
    api.dio.close(force: true);
  });
  test('course model excludes the school gateway even in an old offline cache',
      () {
    final cached = [
      Course.fromJson(
          {'id': 'school', 'language': 'Multi', 'name': 'School Curriculum'}),
      Course.fromJson({
        'id': 'english-essentials',
        'language': 'English',
        'name': 'English',
        'units_count': 11
      }),
    ];
    expect(cached.where((course) => course.isLanguageCourse).single.id,
        'english-essentials');
  });
  test('the language rule does not alter separate school or unit endpoints',
      () async {
    SharedPreferences.setMockInitialValues({});
    final api = ApiClient(await SharedPreferences.getInstance());
    api.dio.httpClientAdapter = _CatalogAdapter();
    for (final path in [
      '/school/courses',
      '/learning/courses/english-essentials/units'
    ]) {
      final result = await api.get(path);
      expect((result.data as List).length, 3);
    }
    api.dio.close(force: true);
  });
}
