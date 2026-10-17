import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/features/school/widgets/renderers/renderer_registry.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'Chemistry sortOrder with strings renders and grades without crash',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ChangeNotifierProvider<LocaleProvider>(
        create: (_) => LocaleProvider(ApiClient(prefs), prefs),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: buildRenderer(
                templateCode: 'custom.sortOrder',
                payload: {
                  'title': 'رتب خطوات الحل',
                  'instruction': 'ضع خطوات حل المسألة بالترتيب الصحيح',
                  'items': [
                    'احسب التغير في درجة الحرارة',
                    'حدد الحرارة النوعية',
                    'عوّض في المعادلة',
                  ],
                },
                lang: 'ar',
                locked: false,
                onAnswer: ({
                  required isCorrect,
                  required score,
                  required answerJson,
                  distractorIndex,
                }) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('احسب التغير في درجة الحرارة'), findsOneWidget);
    expect(find.text('عوّض في المعادلة'), findsOneWidget);
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(3));
  });
}
