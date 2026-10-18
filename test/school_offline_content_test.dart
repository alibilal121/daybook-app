import 'dart:convert';
import 'dart:io';
import 'package:daybook_app/features/school/services/school_offline_content.dart';
import 'package:daybook_app/features/school/models/school_models.dart';
import 'package:daybook_app/widgets/media/content_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'offline media covers nested blocks, relative HTML, CSS and old questions',
      () {
    final content = {
      'blocks': [
        {
          'props': {'audioUrl': 'https://example.com/voice.mp3'}
        }
      ],
      'layout': {
        'html':
            '<img src="/uploads/cell.png"><video poster="https://example.com/poster.jpg"></video><a href="https://example.com/help">Help</a>',
        'css': 'background:url("/media/background.webp")'
      },
      'items': [
        {
          'payload': {'imageUrl': 'https://example.com/question.svg'}
        }
      ],
      'inline': '<img src="data:image/png;base64,aGVsbG8=">',
    };
    expect(schoolOfflineMediaUrls(content), {
      'https://example.com/voice.mp3',
      '/uploads/cell.png',
      'https://example.com/poster.jpg',
      '/media/background.webp',
      'https://example.com/question.svg',
    });
  });

  test('offline pack preserves full lesson and rewrites embedded escaped URLs',
      () {
    final packed = packSchoolOfflineContent({
      'summary': 'Cells',
      'content_json_published': jsonEncode({
        'blocks': [],
        'layout': {'html': '<img src="/uploads/cell.png">', 'css': ''}
      }),
      'items': [
        {
          'id': 'q1',
          'template_code': 'mcq',
          'payload': {'imageUrl': '/uploads/cell.png'}
        }
      ],
    }, {
      '/uploads/cell.png': 'file:///device/cell.png'
    });
    final decoded = jsonDecode(packed) as Map;
    final metadata = decoded['_offlineLesson'] as Map;
    final lesson = SchoolLessonDetail.fromJson({
      'id': 'biology',
      'content_json': decoded,
      'items': metadata['items'],
      'summary': metadata['summary']
    });
    expect(lesson.items.single.id, 'q1');
    expect(lesson.items.single.payload['imageUrl'], 'file:///device/cell.png');
    expect(lesson.layout!.html, contains('file:///device/cell.png'));
    expect(lesson.summary, 'Cells');
  });

  test('school media filenames use a stable URL hash', () {
    expect(stableSchoolMediaHash('hello'), 'a430d84680aabd0b');
    expect(stableSchoolMediaHash('https://example.com/a.png'),
        isNot(stableSchoolMediaHash('https://example.com/b.png')));
  });

  testWidgets('downloaded raster image is read from a device file',
      (tester) async {
    final dir = Directory.systemTemp.createTempSync('offline-image-');
    final file = File('${dir.path}/pixel.png');
    file.writeAsBytesSync(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII='));
    await tester.pumpWidget(MaterialApp(
        home: ContentImage(file.uri.toString(), width: 24, height: 24)));
    expect(tester.widget<Image>(find.byType(Image)).image, isA<FileImage>());
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    dir.deleteSync(recursive: true);
  });

  testWidgets('downloaded SVG image uses the local SVG loader', (tester) async {
    final dir = Directory.systemTemp.createTempSync('offline-svg-');
    final file = File('${dir.path}/diagram.svg');
    file.writeAsStringSync(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24"><rect width="24" height="24" fill="green"/></svg>');
    await tester
        .pumpWidget(MaterialApp(home: ContentImage(file.uri.toString())));
    expect(find.byType(SvgPicture), findsOneWidget);
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    dir.deleteSync(recursive: true);
  });
}
