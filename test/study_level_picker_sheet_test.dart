import 'helpers/ui_test_locale.dart';
import 'package:daybook_app/screens/settings/study_level_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

final levels = <Map<String, dynamic>>[
  {'id': 'g10', 'name_en': 'Grade 10', 'name_ar': 'الرابع الإعدادي'},
  {'id': 'g12', 'name_en': 'Grade 12', 'name_ar': 'السادس الإعدادي'},
];
final branches = <String, List<Map<String, dynamic>>>{
  'g12': [
    {'id': 'science', 'name_en': 'Scientific', 'name_ar': 'العلمي'},
    {'id': 'literature', 'name_en': 'Literary', 'name_ar': 'الأدبي'},
  ],
};

Future<void> showPicker(
  WidgetTester tester, {
  required String language,
  required Future<bool> Function(String, String?) onPick,
}) async {
  await tester.pumpWidget(withUiLocale(MaterialApp(
    locale: Locale(language),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(
      body: Builder(
          builder: (context) => Center(
                child: ElevatedButton(
                  child: const Text('OPEN'),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => StudyLevelPickerSheet(
                      language: language,
                      grades: levels,
                      branchesByGrade: branches,
                      currentGradeId: 'g12',
                      currentBranchId: 'science',
                      onSelected: onPick,
                    ),
                  ),
                ),
              )),
    ),
  )));
  await tester.tap(find.text('OPEN'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('React-style grade and branch picker saves only final choice',
      (tester) async {
    final selections = <(String, String?)>[];
    await showPicker(tester, language: 'en', onPick: (grade, branch) async {
      selections.add((grade, branch));
      return true;
    });
    expect(find.text('Choose your study level'), findsOneWidget);
    expect(find.text('Grade 12'), findsOneWidget);
    await tester.tap(find.text('Grade 12'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your branch'), findsOneWidget);
    expect(selections, isEmpty);
    await tester.tap(find.text('Literary'));
    await tester.pumpAndSettle();
    expect(selections, [('g12', 'literature')]);
    expect(find.text('OPEN'), findsOneWidget);
    expect(find.text('Choose your branch'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic RTL shows selected grade and lets user choose a level',
      (tester) async {
    final selections = <(String, String?)>[];
    await showPicker(tester, language: 'ar', onPick: (grade, branch) async {
      selections.add((grade, branch));
      return true;
    });
    expect(find.text('اختر المرحلة الدراسية'), findsOneWidget);
    expect(find.text('الحالية'), findsOneWidget);
    await tester.tap(find.text('الرابع الإعدادي'));
    await tester.pumpAndSettle();
    expect(selections, [('g10', null)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed enrollment does not dismiss the study level picker',
      (tester) async {
    await showPicker(tester, language: 'en', onPick: (_, __) async => false);
    await tester.tap(find.text('Grade 10'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your study level'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
