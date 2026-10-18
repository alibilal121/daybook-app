import 'dart:convert';

import 'package:flutter/material.dart' show Color, Colors;
import 'package:flutter/services.dart' show rootBundle;

import '../../models/school_models.dart';

/// One block as the lesson shell sees it.
class LessonShellBlock {
  const LessonShellBlock({
    required this.id,
    required this.key,
    required this.type,
    required this.props,
    required this.interactive,
    required this.label,
  });

  /// Matches `data-block="…"` in layout.html.
  final String id;

  /// Key answers are saved under (differs from [id] for `custom.exercise`).
  final String key;

  /// Block type without the `custom.` prefix.
  final String type;
  final Map<String, dynamic> props;

  /// Counts towards lesson progress.
  final bool interactive;

  /// Human name, used when the block opens natively.
  final String label;

  Map<String, dynamic> toJson() => {
        'id': id,
        'key': key,
        'type': type,
        'props': props,
        'interactive': interactive,
        'label': label,
      };
}

/// Builds the self-contained HTML page for a custom-layout lesson.
///
/// Everything the page needs is inlined: the shell runtime and styles
/// (assets/lesson_shell/), the app's brand colours, the lesson's layout
/// CSS/HTML, its blocks and the student's saved answers. The page makes no
/// API calls and needs no login; the only network traffic is whatever the
/// author's layout references (images, fonts, YouTube).
class LessonDocument {
  LessonDocument._();

  /// Origin the page pretends to live on. Relative URLs in layout.html
  /// resolve exactly as they do on the website, and YouTube embeds get a
  /// valid referrer.
  static const webOrigin = 'https://erydu.com';

  static String baseUrlFor(String lessonId) =>
      '$webOrigin/school/lessons/${Uri.encodeComponent(lessonId)}';

  static const _jsAsset = 'assets/lesson_shell/lesson_shell.js';
  static const _cssAsset = 'assets/lesson_shell/lesson_shell.css';
  static String? _js;
  static String? _css;
  static String? _font;

  /// Loads the shell assets once. Call early (e.g. in initState) to shave a
  /// few milliseconds off the first open.
  static Future<void> preload() async {
    _js ??= await rootBundle.loadString(_jsAsset);
    _css ??= await rootBundle.loadString(_cssAsset);
    _font ??= base64Encode((await rootBundle
            .load('assets/fonts/Rubik/Rubik-VariableFont_wght.ttf'))
        .buffer
        .asUint8List());
  }

  static Future<String> build({
    required String title,
    required LessonLayout layout,
    required List<LessonShellBlock> blocks,
    required Map<String, Map<String, dynamic>> answers,
    required String lang,
    required Color primary,
    required String mediaBaseUrl,
    String extraScript = '',
  }) async {
    await preload();
    final isAr = lang == 'ar';
    final rtl = lang == 'ar' || lang == 'ku';

    final payload = <String, dynamic>{
      'lang': lang,
      'mediaBase': mediaBaseUrl,
      'strings': _strings(isAr),
      'layoutHtml': layout.html,
      'blocks': [for (final b in blocks) b.toJson()],
      'answered': {
        for (final e in answers.entries)
          e.key: {
            'correct': e.value['is_correct'] == true,
            'answer': _decodeAnswer(e.value['answer_json']),
          },
      },
    };

    // \u003c keeps "</script>" and "<!--" inside strings from ending the tag.
    final json = jsonEncode(payload).replaceAll('<', r'\u003c');

    return '''<!doctype html>
<html lang="${_attr(lang)}" dir="${rtl ? 'rtl' : 'ltr'}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover">
<meta name="color-scheme" content="light">
<meta name="format-detection" content="telephone=no">
<title>${_text(title)}</title>
<style>@font-face{font-family:Rubik;src:url(data:font/ttf;base64,$_font) format('truetype');font-weight:100 900;font-style:normal;font-display:swap}</style>
<style id="db-shell">${_styleSafe(_css!)}</style>
<style id="db-theme">${_themeCss(primary)}</style>
<style id="db-layout">${_styleSafe(layout.css)}</style>
</head>
<body>
<main id="db-lesson" class="lesson-custom-scope"></main>
<script type="application/json" id="db-lesson-data">$json</script>
<script>${_js!}</script>
${extraScript.isEmpty ? '' : '<script>' + _scriptSafe(extraScript) + '</script>'}
</body>
</html>''';
  }

  // ── Helpers ──────────────────────────────────────────────────────────

  static Map<String, String> _strings(bool ar) => ar
      ? const {
          'true': 'صح',
          'false': 'خطأ',
          'correct': 'إجابة صحيحة',
          'incorrect': 'ليست صحيحة. الإجابة الصحيحة مُعلَّمة بالأخضر.',
          'tapToStart': 'اضغط للبدء',
          'tapToOpen': 'اضغط للعرض',
          'completed': 'مكتمل، اضغط للمراجعة',
          'activity': 'نشاط تفاعلي',
          'playVideo': 'تشغيل الفيديو',
        }
      : const {
          'true': 'True',
          'false': 'False',
          'correct': 'Correct',
          'incorrect': 'Not quite. The correct answer is marked in green.',
          'tapToStart': 'Tap to start',
          'tapToOpen': 'Tap to open',
          'completed': 'Done. Tap to review',
          'activity': 'Activity',
          'playVideo': 'Play video',
        };

  /// Brand colours from the Flutter theme. The lesson canvas itself stays
  /// light in dark mode because authors design their layouts in light.
  static String _themeCss(Color primary) {
    final soft =
        Color.alphaBlend(primary.withValues(alpha: 0.12), Colors.white);
    final ink = Color.lerp(primary, Colors.black, 0.28)!;
    return ':root{--db-primary:${_hex(primary)};'
        '--db-primary-soft:${_hex(soft)};'
        '--db-primary-ink:${_hex(ink)};}';
  }

  static String _hex(Color c) {
    final rgb = c.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0')}';
  }

  static Object? _decodeAnswer(Object? raw) {
    if (raw is String && raw.isNotEmpty) {
      try {
        return jsonDecode(raw);
      } catch (_) {
        return raw;
      }
    }
    return raw;
  }

  static String _scriptSafe(String js) =>
      js.replaceAll(RegExp(r'</script', caseSensitive: false), r'<\/script');

  static String _styleSafe(String css) =>
      css.replaceAll(RegExp(r'</style', caseSensitive: false), r'<\/style');

  static String _text(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  static String _attr(String s) => _text(s).replaceAll('"', '&quot;');
}

/// Strips the `custom.` prefix so `custom.quiz` and `quiz` match.
String normalizeBlockType(String type) =>
    type.startsWith('custom.') ? type.substring(7) : type;

/// Friendly name for a block that opens with the native renderer.
String activityLabel(String type, {required bool isAr}) {
  final t = normalizeBlockType(type);
  const labels = <String, (String, String)>{
    'exercise': ('Exercise', 'تمرين'),
    'writing': ('Writing', 'كتابة'),
    'matching': ('Match the pairs', 'وصّل الأزواج'),
    'flashcards': ('Flashcards', 'بطاقات تعليمية'),
    'fill_blank': ('Fill in the blanks', 'املأ الفراغات'),
    'fillBlanks': ('Fill in the blanks', 'املأ الفراغات'),
    'fill_blanks': ('Fill in the blanks', 'املأ الفراغات'),
    'drag_match': ('Drag and match', 'اسحب وطابق'),
    'dragWords': ('Drag the words', 'اسحب الكلمات'),
    'drag_words': ('Drag the words', 'اسحب الكلمات'),
    'sorting': ('Put in order', 'رتّب'),
    'sortOrder': ('Put in order', 'رتّب'),
    'sort_order': ('Put in order', 'رتّب'),
    'step_solver': ('Solve step by step', 'حلّ خطوة بخطوة'),
    'timed_mock': ('Timed practice', 'تدريب موقوت'),
    'typeAnswer': ('Type the answer', 'اكتب الإجابة'),
    'type_answer': ('Type the answer', 'اكتب الإجابة'),
    'markWords': ('Mark the words', 'حدّد الكلمات'),
    'mark_words': ('Mark the words', 'حدّد الكلمات'),
    'unscramble': ('Unscramble', 'رتّب الحروف'),
    'sentenceBuilder': ('Build the sentence', 'كوّن الجملة'),
    'sentence_builder': ('Build the sentence', 'كوّن الجملة'),
    'oddOneOut': ('Odd one out', 'الكلمة الغريبة'),
    'odd_one_out': ('Odd one out', 'الكلمة الغريبة'),
    'categorize': ('Sort into groups', 'صنّف في مجموعات'),
    'memory': ('Memory game', 'لعبة الذاكرة'),
    'wordSearch': ('Word search', 'البحث عن الكلمات'),
    'word_search': ('Word search', 'البحث عن الكلمات'),
    'wordGuess': ('Guess the word', 'خمّن الكلمة'),
    'word_guess': ('Guess the word', 'خمّن الكلمة'),
    'crossword': ('Crossword', 'الكلمات المتقاطعة'),
    'speedQuiz': ('Speed quiz', 'مسابقة سريعة'),
    'speed_quiz': ('Speed quiz', 'مسابقة سريعة'),
    'balloonPop': ('Balloon pop', 'فرقعة البالونات'),
    'balloon_pop': ('Balloon pop', 'فرقعة البالونات'),
    'mysteryBoxes': ('Mystery boxes', 'الصناديق الغامضة'),
    'mystery_boxes': ('Mystery boxes', 'الصناديق الغامضة'),
    'spinWheel': ('Spin the wheel', 'أدر العجلة'),
    'spin_wheel': ('Spin the wheel', 'أدر العجلة'),
    'answerCannon': ('Answer cannon', 'مدفع الإجابات'),
    'answer_cannon': ('Answer cannon', 'مدفع الإجابات'),
    'answerCatcher': ('Catch the answer', 'التقط الإجابة'),
    'answer_catcher': ('Catch the answer', 'التقط الإجابة'),
    'snakeKnowledge': ('Knowledge snake', 'ثعبان المعرفة'),
    'snake_knowledge': ('Knowledge snake', 'ثعبان المعرفة'),
    'hotspot': ('Find the spot', 'حدّد الموضع'),
    'labelDiagram': ('Label the diagram', 'سمِّ أجزاء الرسم'),
    'label_diagram': ('Label the diagram', 'سمِّ أجزاء الرسم'),
    'imageChoice': ('Pick the picture', 'اختر الصورة'),
    'image_choice': ('Pick the picture', 'اختر الصورة'),
    'listenChoose': ('Listen and choose', 'استمع واختر'),
    'listen_choose': ('Listen and choose', 'استمع واختر'),
    'estimate': ('Estimate', 'قدّر'),
    'quiz': ('Question', 'سؤال'),
    'trueFalse': ('True or false', 'صح أم خطأ'),
    'true_false': ('True or false', 'صح أم خطأ'),
  };
  final hit = labels[t];
  if (hit != null) return isAr ? hit.$2 : hit.$1;
  if (isAr) return 'نشاط تفاعلي';
  final words = t
      .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .replaceAll('_', ' ')
      .trim();
  return words.isEmpty
      ? 'Activity'
      : '${words[0].toUpperCase()}${words.substring(1).toLowerCase()}';
}
