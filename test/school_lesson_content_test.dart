import 'dart:convert';
import 'dart:io';

import 'package:daybook_app/features/school/models/school_models.dart';
import 'package:daybook_app/features/school/widgets/lesson_layout/lesson_document.dart';
import 'package:daybook_app/features/school/widgets/renderers/media/heading_block.dart';
import 'package:daybook_app/features/school/widgets/renderers/media/paragraph_block.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> textBlock(String type, String text) => {
      'id': '$type-block',
      'type': type,
      'props': {'level': 1, 'islamicRole': type == 'heading' ? 'hero' : 'text'},
      'content': [
        {'type': 'text', 'text': text, 'styles': <String, dynamic>{}}
      ],
    };

Future<String> documentFor(SchoolLessonDetail lesson) => LessonDocument.build(
      title: lesson.title,
      layout: lesson.layout!,
      blocks: [
        for (final b in lesson.blocks)
          LessonShellBlock(
            id: b.id,
            key: b.id,
            type: normalizeBlockType(b.type),
            props: b.props,
            interactive: b.type == 'custom.quiz',
            label: b.type,
          ),
      ],
      answers: {},
      lang: 'ar',
      primary: const Color(0xff0f766e),
      mediaBaseUrl: 'https://media.example.invalid/api',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('preserves BlockNote spans and metadata without mutating input', () {
    final raw = textBlock('heading', 'قصة أصحاب الكهف');
    final before = jsonEncode(raw);
    final block = SchoolBlock.fromJson(raw);
    expect(block.props['content'], raw['content']);
    expect(block.props['level'], 1);
    expect(block.props['islamicRole'], 'hero');
    expect(jsonEncode(raw), before);
    expect((raw['props'] as Map).containsKey('content'), isFalse);
  });

  test('preserves legacy props and prefers authored top-level content', () {
    for (final props in [
      {'text': 'legacy text'},
      {
        'content': [
          {'text': 'legacy spans'}
        ]
      },
      {
        'question': 'Q',
        'options': ['A', 'B'],
        'correct': 0
      },
    ]) {
      expect(SchoolBlock.fromJson({'props': props}).props, props);
      expect(
          SchoolBlock.fromJson({'props': props, 'content': null}).props, props);
    }
    final block = SchoolBlock.fromJson({
      'props': {
        'content': [
          {'text': 'old'}
        ]
      },
      'content': [
        {'text': 'published'}
      ],
    });
    expect(block.props['content'], [
      {'text': 'published'}
    ]);
  });

  testWidgets('native heading and paragraph display API text in Arabic',
      (tester) async {
    final heading =
        SchoolBlock.fromJson(textBlock('heading', 'قصة أصحاب الكهف'));
    final paragraph =
        SchoolBlock.fromJson(textBlock('paragraph', 'نص الدرس كامل'));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Column(children: [
        HeadingBlock(payload: heading.props, rtl: true),
        ParagraphBlock(payload: paragraph.props, rtl: true),
      ])),
    ));
    expect(find.text('قصة أصحاب الكهف'), findsOneWidget);
    expect(find.text('نص الدرس كامل', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('document carries complete spans and safely embeds script-like text',
      () async {
    final lesson = SchoolLessonDetail.fromJson({
      'id': 'regression',
      'status': 'published',
      'title_ar': 'درس',
      'content_json_published': jsonEncode({
        'layout': {
          'html': '<div data-block="paragraph-block"></div>',
          'css': ''
        },
        'blocks': [
          textBlock('paragraph', '</script><img src=x onerror=alert(1)>')
        ],
      }),
    });
    final html = await documentFor(lesson);
    final encoded = RegExp(
      r'<script type="application/json" id="db-lesson-data">([\s\S]*?)</script>',
    ).firstMatch(html)!.group(1)!;
    expect(encoded, isNot(contains('</script>')));
    final payload = jsonDecode(encoded) as Map;
    expect(payload['blocks'][0]['props']['content'][0]['text'],
        '</script><img src=x onerror=alert(1)>');
  });

  // Optional read-only snapshots exercise the actual published lessons through
  // the same Dart parser and HTML builder used by Flutter.
  final fixturePath = Platform.environment['LESSON_FIXTURES'];
  final outputPath = Platform.environment['LESSON_HTML_OUTPUT'];
  if (fixturePath != null && outputPath != null) {
    test(
        'published lesson snapshots retain every text block in WebView payload',
        () async {
      final snapshots =
          jsonDecode(File(fixturePath).readAsStringSync()) as List;
      final output = Directory(outputPath)..createSync(recursive: true);
      for (final snapshot in snapshots) {
        final raw = Map<String, dynamic>.from(snapshot as Map);
        final lesson = SchoolLessonDetail.fromJson(raw);
        final source = raw['content_json_published'] is String
            ? jsonDecode(raw['content_json_published'] as String)
            : raw['content_json_published'];
        for (var i = 0; i < lesson.blocks.length; i++) {
          final authored = source['blocks'][i]['content'];
          if (authored != null) {
            expect(lesson.blocks[i].props['content'], authored);
          }
        }
        expect(lesson.hasLayout, isTrue);
        File('${output.path}/${lesson.id}.html')
            .writeAsStringSync(await documentFor(lesson));
      }
    });
  }
}
