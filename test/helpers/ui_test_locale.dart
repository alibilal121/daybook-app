import 'dart:convert';
import 'dart:io';

import 'package:daybook_app/core/i18n/app_strings.dart';
import 'package:daybook_app/core/i18n/language.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// Isolated UI tests use the same complete, shipped catalog as the app.
class UiTestLocale extends ChangeNotifier implements LocaleProvider {
  UiTestLocale([String code = 'en'])
      : strings = AppStrings(
          strings: Map<String, String>.from(
              jsonDecode(File('assets/i18n/$code.json').readAsStringSync())
                  as Map),
          langCode: code,
          isRtl: code == 'ar',
        );

  @override
  final AppStrings strings;
  @override
  bool get isRtl => strings.isRtl;
  @override
  bool get loading => false;
  @override
  Locale get locale => Locale(strings.langCode);
  @override
  Language get current =>
      strings.langCode == 'ar' ? Language.defaultLanguage : Language.english;
  @override
  List<Language> get languages => [Language.defaultLanguage, Language.english];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget withUiLocale(Widget child, {String code = 'en'}) =>
    ChangeNotifierProvider<LocaleProvider>(
      create: (_) => UiTestLocale(code),
      child: child,
    );
