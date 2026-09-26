import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/features/hear_it/hear_it_panel.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serves canned /clips/* responses; records requests.
class FakeApi extends ApiClient {
  FakeApi(super.prefs);
  final calls = <String>[];

  Map<String, dynamic> _hit(int id, String text, int start) => {
        'id': id, 'start_ms': start, 'end_ms': start + 2000, 'text': text,
        'translation': 'T$id', 'romanization': 'R$id',
        'highlight': [[0, 2]],
        // Uploaded source: video_player has no platform in tests, so the
        // player shows its error state — the panel around it is what we test.
        'video': {'id': 1, 'lang': 'zh', 'source': 'upload', 'media_url': '/media/video/a.webm', 'title': 'Tea talk', 'speaker': 'Li Na'},
      };

  @override
  Future<Response> get(String path, {Map<String, dynamic>? queryParams}) async {
    calls.add('$path ${queryParams ?? {}}');
    final data = switch (path) {
      '/clips/search' => queryParams?['q'] == 'none'
          ? {'total': 0, 'items': [], 'next_offset': null}
          : {
              'total': 2,
              'items': [_hit(1, '谢谢你的茶！', 1000), _hit(2, '我很喜欢。谢谢！', 7000)],
              'next_offset': null,
            },
      _ => <String, dynamic>{'context': {'before': [{'text': '前一句'}], 'after': []}},
    };
    return Response(requestOptions: RequestOptions(path: path), data: data, statusCode: 200);
  }
}

Future<FakeApi> pumpPanel(WidgetTester tester, String query) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final api = FakeApi(prefs);
  await tester.pumpWidget(MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider(create: (_) => LocaleProvider(api, prefs)),
    ],
    child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: HearItPanel(query: query, lang: 'zh')))),
  ));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('searches in the course language and shows the first clip', (tester) async {
    final api = await pumpPanel(tester, '谢谢');
    expect(api.calls.first, contains('/clips/search'));
    expect(api.calls.first, contains('lang: zh'));
    expect(find.textContaining('谢谢你的茶'), findsOneWidget);
    expect(find.text('T1'), findsOneWidget); // translation on by default
    expect(find.text('R1'), findsOneWidget); // pinyin on by default
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('next clip, translation toggle and more context work', (tester) async {
    await pumpPanel(tester, '谢谢');
    await tester.ensureVisible(find.byTooltip('Next clip'));
    await tester.tap(find.byTooltip('Next clip'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.textContaining('我很喜欢'), findsWidgets);

    await tester.ensureVisible(find.text('Translation'));
    await tester.tap(find.text('Translation'));
    await tester.pumpAndSettle();
    expect(find.text('T2'), findsNothing);

    await tester.ensureVisible(find.text('More context'));
    await tester.tap(find.text('More context'));
    await tester.pumpAndSettle();
    expect(find.text('前一句'), findsOneWidget);
  });

  testWidgets('empty result shows a friendly message', (tester) async {
    await pumpPanel(tester, 'none');
    expect(find.textContaining('No clips yet'), findsOneWidget);
  });
}
