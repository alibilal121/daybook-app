import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/screens/support/support_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _info = {
  'enabled': true,
  'chat_enabled': true,
  'app_name': 'Erydu',
  'tagline_en': 'Learn languages.',
  'tagline_ar': 'تعلّم اللغات.',
  'email': 'support@erydu.com',
  'phone': '07734491814',
  'whatsapp_number': '9647734491814',
  'hours_en': 'Every day 9 to 21',
  'hours_ar': 'كل يوم من 9 إلى 21',
  'bot_enabled': true,
  'bot_name': 'Erydu Assistant',
  'faq': [
    {'q_en': 'How much is Pro?', 'a_en': '20,000 IQD a year.', 'q_ar': 'كم سعر برو؟', 'a_ar': '20,000 دينار في السنة.'},
  ],
};

class FakeApi extends ApiClient {
  FakeApi(super.prefs, {this.info = _info, this.failAsk = false});
  final Map<String, dynamic> info;
  final bool failAsk;
  final posts = <String>[];

  @override
  Future<Response> get(String path, {Map<String, dynamic>? queryParams}) async =>
      Response(requestOptions: RequestOptions(path: path), data: info, statusCode: 200);

  @override
  Future<Response> post(String path, {dynamic data}) async {
    posts.add(path);
    if (path == '/support/ask') {
      if (failAsk) throw DioException(requestOptions: RequestOptions(path: path));
      return Response(requestOptions: RequestOptions(path: path), data: {'answer': 'It is 20,000 IQD.'}, statusCode: 200);
    }
    return Response(requestOptions: RequestOptions(path: path), data: {'conversation_id': 7}, statusCode: 200);
  }
}

Future<FakeApi> pump(WidgetTester tester, {String lang = 'en', Map<String, dynamic> info = _info, bool failAsk = false}) async {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'ui_locale_code': lang});
  final prefs = await SharedPreferences.getInstance();
  final api = FakeApi(prefs, info: info, failAsk: failAsk);
  await tester.pumpWidget(MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider(create: (_) => LocaleProvider(api, prefs)),
    ],
    child: MaterialApp(
      locale: Locale(lang),
      supportedLocales: [Locale(lang)],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SupportScreen(),
    ),
  ));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('shows every way to reach us, the assistant and the questions', (tester) async {
    await pump(tester);
    expect(find.text('Erydu · Support'), findsOneWidget);
    expect(find.text('Chat with our team'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('+9647734491814'), findsOneWidget);
    expect(find.text('07734491814'), findsOneWidget);
    expect(find.text('support@erydu.com'), findsOneWidget);
    expect(find.text('Every day 9 to 21'), findsOneWidget);
    expect(find.text('ASK THE ASSISTANT'), findsOneWidget);
    expect(find.text('How much is Pro?'), findsOneWidget);
  });

  testWidgets('a common question opens its answer', (tester) async {
    await pump(tester);
    expect(find.text('20,000 IQD a year.'), findsNothing);
    await tester.tap(find.text('How much is Pro?'));
    await tester.pumpAndSettle();
    expect(find.text('20,000 IQD a year.'), findsOneWidget);
  });

  testWidgets('the assistant sends the question and shows the answer', (tester) async {
    final api = await pump(tester);
    await tester.enterText(find.byType(TextField), 'How much?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(api.posts, contains('/support/ask'));
    expect(find.text('How much?'), findsOneWidget);
    expect(find.text('It is 20,000 IQD.'), findsOneWidget);
  });

  testWidgets('a failed assistant call shows a friendly message', (tester) async {
    await pump(tester, failAsk: true);
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.textContaining('assistant is busy'), findsOneWidget);
  });

  testWidgets('chat with the team opens the support conversation', (tester) async {
    final api = await pump(tester);
    await tester.tap(find.text('Chat with our team'));
    await tester.pump();
    expect(api.posts, contains('/support/open'));
  });

  testWidgets('Arabic labels and Arabic common questions', (tester) async {
    await pump(tester, lang: 'ar');
    expect(find.text('Erydu · الدعم'), findsOneWidget);
    expect(find.text('الدردشة مع الفريق'), findsOneWidget);
    expect(find.text('واتساب'), findsOneWidget);
    expect(find.text('كم سعر برو؟'), findsOneWidget);
    expect(find.text('كل يوم من 9 إلى 21'), findsOneWidget);
  });

  testWidgets('without the assistant or questions those parts are hidden', (tester) async {
    await pump(tester, info: {..._info, 'bot_enabled': false, 'faq': []});
    expect(find.text('ASK THE ASSISTANT'), findsNothing);
    expect(find.text('COMMON QUESTIONS'), findsNothing);
    expect(find.text('Chat with our team'), findsOneWidget);
  });

  testWidgets('support switched off says so', (tester) async {
    await pump(tester, info: {'enabled': false});
    expect(find.text('Support is not available right now.'), findsOneWidget);
  });
}
