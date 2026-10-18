import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show compute;

import '../../models/school_models.dart';

/// Adapts authored Grade 12 book formats to the same locally rendered page
/// contract used by Islamic, without modifying the API or the React website.
class PreparedSchoolPage {
  const PreparedSchoolPage({
    required this.layout,
    required this.blocks,
    this.script = '',
  });

  final LessonLayout layout;
  final List<SchoolBlock> blocks;
  final String script;
}

Future<PreparedSchoolPage> prepareSchoolPage({
  required LessonLayout layout,
  required List<SchoolBlock> blocks,
  Map<String, dynamic>? physicsBook,
}) async {
  // Literature keeps its complete reading interface inside a published block,
  // rather than in layout.html. The original placeholder contains no text.
  for (final block in blocks) {
    final mirror = block.props['pdfMirror'];
    if (mirror is Map && mirror['sourceFormat'] == 'semantic-html') {
      final html = mirror['html'];
      if (html is String && html.trim().isNotEmpty) {
        return PreparedSchoolPage(
          layout: LessonLayout(
            html: html,
            css: mirror['css'] is String ? mirror['css'] as String : layout.css,
          ),
          blocks: const [],
          script: mirror['js'] is String ? mirror['js'] as String : '',
        );
      }
    }
  }

  if (layout.html.contains('data-physlab')) {
    final archive = physicsBook?['sourceArchive'];
    if (archive is String &&
        archive.isNotEmpty &&
        physicsBook?['sourceArchiveEncoding'] == 'gzip-json-v1') {
      try {
        final sourceHtml = await compute(renderPhysicsArchive, archive);
        if (sourceHtml.trim().isNotEmpty) {
          return PreparedSchoolPage(
            layout: LessonLayout(
              html: sourceHtml + _physicsActivities(blocks),
              css: _physicsCss,
            ),
            blocks: const [],
          );
        }
      } catch (error) {
        // A corrupt archive must not produce an empty lesson. The authored
        // preview blocks still provide a readable fallback.
      }
    }
    return PreparedSchoolPage(
      layout: LessonLayout(
        html: _physicsBlocks(blocks),
        css: _physicsCss,
      ),
      blocks: const [],
    );
  }

  // Chemistry has already substituted every source-page template token into
  // layout.html. Adding those same blocks after the page duplicates the book.
  if (layout.html.contains('chem-book') &&
      !layout.html.contains('data-block=')) {
    return PreparedSchoolPage(layout: layout, blocks: const []);
  }

  // BioLab keeps its full text in blocks but its HTML is an introductory
  // frame without data-block hosts. Place each block explicitly to retain
  // authored text and differentiated section styling.
  if (layout.html.contains('data-biolab') &&
      !layout.html.contains('data-block=')) {
    final html = StringBuffer(layout.html)
      ..write('<div class="erydu-bio-sections" dir="rtl">');
    for (final block in blocks) {
      final role = _attr(block.props['biologyRole']?.toString() ?? 'text');
      final title = block.props['biologyTitle']?.toString() ?? '';
      html.write('<section class="erydu-bio-card" data-role="' + role + '">');
      if (title.isNotEmpty) {
        html.write('<h2>' + _escape(title) + '</h2>');
      }
      html.write('<div data-block="' + _attr(block.id) + '"></div></section>');
    }
    html.write('</div>');
    return PreparedSchoolPage(
      layout: LessonLayout(
        html: html.toString(),
        css: layout.css + _biologyCss,
      ),
      blocks: blocks,
    );
  }

  // Islamic, English and Arabic grammar explicitly position every block.
  // Preserve their published layouts and normal answer bridge unchanged.
  return PreparedSchoolPage(layout: layout, blocks: blocks);
}

String _escape(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

String _attr(String text) => _escape(text);

String _physicsActivities(List<SchoolBlock> blocks) {
  final html = StringBuffer();
  for (final block in blocks) {
    final role = block.props['physicsRole'];
    if (role != 'labV2' && role != 'experiment') continue;
    html.write('<section class="erydu-phys-item">');
    html.write('<h3>' +
        _escape(block.props['title']?.toString() ?? 'مختبر الفيزياء') +
        '</h3>');
    html.write('<p>' + _escape(block.props['text']?.toString() ?? '') + '</p>');
    html.write('</section>');
  }
  return html.toString();
}

String _physicsBlocks(List<SchoolBlock> blocks) {
  final html = StringBuffer('<article class="erydu-phys-book" dir="rtl">');
  for (final block in blocks) {
    final props = block.props;
    final role = props['physicsRole']?.toString() ?? '';
    html.write(
        '<section class="erydu-phys-item" data-role="' + _attr(role) + '">');
    final title = props['title']?.toString() ?? '';
    if (title.isNotEmpty) html.write('<h3>' + _escape(title) + '</h3>');
    final text = props['text']?.toString() ?? '';
    if (text.isNotEmpty) html.write('<p>' + _escape(text) + '</p>');
    if (props['formula'] != null) {
      html.write('<div class="erydu-phys-formula" dir="ltr">' +
          _escape(props['formula'].toString()) +
          '</div>');
    }
    final items = props['items'];
    if (items is List) {
      html.write('<ul>');
      for (final item in items) {
        if (item is Map) {
          final id = item['id']?.toString() ?? '';
          final name = _escape(item['title']?.toString() ?? '');
          if (id.isNotEmpty) {
            html.write('<li><a href="/school/lessons/' +
                Uri.encodeComponent(id) +
                '">' +
                name +
                '</a></li>');
          } else {
            html.write('<li>' + name + '</li>');
          }
        } else {
          html.write('<li>' + _escape(item.toString()) + '</li>');
        }
      }
      html.write('</ul>');
    }
    final answer = props['answer'];
    if (answer is List && answer.isNotEmpty) {
      html.write('<details><summary>إظهار الجواب</summary>');
      for (final part in answer) {
        html.write('<p>' + _escape(part.toString()) + '</p>');
      }
      html.write('</details>');
    }
    if (props['options'] is List) {
      html.write('<ol>');
      for (final option in props['options'] as List) {
        html.write('<li>' + _escape(option.toString()) + '</li>');
      }
      html.write('</ol>');
      final correct = props['answerIndex'];
      if (correct is int)
        html.write('<details><summary>الإجابة الصحيحة</summary><p>' +
            _escape((props['options'] as List)[correct].toString()) +
            '</p></details>');
    }
    html.write('</section>');
  }
  html.write('</article>');
  return html.toString();
}

/// A source archive has full Physics pages in {page: {items: [...]}}.
/// Running in a background isolate avoids blocking the Flutter UI while
/// expanding the compressed source and generating semantic, responsive HTML.
String renderPhysicsArchive(String encoded) {
  final raw = GZipDecoder().decodeBytes(base64Decode(encoded));
  final decoded = jsonDecode(utf8.decode(raw));
  if (decoded is! Map) throw const FormatException('Invalid physics pages');
  final html = StringBuffer('<article class="erydu-phys-book" dir="rtl">');
  var visualBytes = 0;
  final pages = decoded.entries.toList()
    ..sort((a, b) => (int.tryParse(a.key.toString()) ?? 0)
        .compareTo(int.tryParse(b.key.toString()) ?? 0));
  for (final entry in pages) {
    final page = entry.value;
    if (page is! Map) continue;
    html.write('<section class="erydu-phys-page"><h2>صفحة ' +
        _escape(entry.key.toString()) +
        '</h2>');
    final items = page['items'];
    if (items is List) {
      for (final item in items) {
        if (item is! Map) continue;
        final kind = item['kind']?.toString() ?? 'reading';
        html.write('<section class="erydu-phys-item" data-kind="' +
            _attr(kind) +
            '">');
        final title = item['title']?.toString() ?? '';
        if (title.isNotEmpty) {
          html.write('<h3>' + _escape(title) + '</h3>');
        }
        final parts = item['parts'];
        if (parts is List) {
          for (final part in parts) {
            if (part is! Map) continue;
            final text = part['text'];
            if (text is String && text.trim().isNotEmpty) {
              html.write(
                  '<p>' + _escape(text).replaceAll('\n', '<br>') + '</p>');
            }
            final visual = part['visual'];
            if (visual is Map) {
              final svg = _sourceSvg(visual);
              if (svg.isNotEmpty) {
                // Keep every published figure. Large pages defer painting
                // their remaining diagrams until the student expands them,
                // rather than silently dropping diagrams to save memory.
                if (visualBytes + svg.length <= 2300000) {
                  html.write(svg);
                  visualBytes += svg.length;
                } else {
                  html.write('<details class="erydu-phys-large-art"><summary>'
                      'عرض الرسم التوضيحي</summary>');
                  html.write(svg);
                  html.write('</details>');
                }
              }
            }
          }
        }
        html.write('</section>');
      }
    }
    html.write('</section>');
  }
  html.write('</article>');
  return html.toString();
}

String _sourceSvg(Map visual) {
  final width = visual['width'];
  final height = visual['height'];
  final paths = visual['paths'];
  if (width is! num ||
      height is! num ||
      width <= 0 ||
      height <= 0 ||
      width > 10000 ||
      height > 10000 ||
      paths is! List) return '';
  final svg = StringBuffer(
      '<svg class="erydu-phys-art" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' +
          width.toString() +
          ' ' +
          height.toString() +
          '" role="img" aria-label="رسم توضيحي">');
  for (final path in paths) {
    if (path is! List || path.isEmpty || path[0] is! String) continue;
    final d = path[0] as String;
    final x = path.length > 1 && path[1] is num ? path[1] : 0;
    final y = path.length > 2 && path[2] is num ? path[2] : 0;
    svg.write('<path transform="translate(' +
        x.toString() +
        ' ' +
        y.toString() +
        ')" d="' +
        _attr(d) +
        '"/>');
  }
  svg.write('</svg>');
  return svg.toString();
}

const _physicsCss = '''
.erydu-phys-book{direction:rtl;padding:12px 10px 40px;color:#18332f;line-height:2;font-family:Rubik,Tahoma,sans-serif}
.erydu-phys-page{margin:0 0 25px}.erydu-phys-page>h2{color:#2b6e63;font-size:16px;margin:20px 3px}
.erydu-phys-item{border:1px solid #d9e6e0;border-radius:18px;margin:14px 0;padding:18px;background:#fff;overflow-wrap:anywhere}
.erydu-phys-item[data-kind=question]{border-right:5px solid #2b6e63}
.erydu-phys-item h3{font-size:18px;color:#1f544b;margin:0 0 12px;line-height:1.7}
.erydu-phys-item p{font-size:16px;white-space:normal;margin:6px 0}
.erydu-phys-art{display:block;width:100%;height:auto;max-height:520px;object-fit:contain;overflow:visible;margin:12px auto;fill:#172e2b}
.erydu-phys-formula{background:#f0f5f2;color:#12322b;border-radius:12px;text-align:center;padding:12px;direction:ltr}
.erydu-phys-item details{margin-top:12px;border-top:1px solid #dae6df;padding:10px 0}
.erydu-phys-item summary{color:#2b6e63;font-weight:700;cursor:pointer}
.erydu-phys-large-art{border-top:1px solid #dce9e2;margin:12px 0;padding:8px 0}
.erydu-phys-item a{color:#22685c}
''';

const _biologyCss = '''
.erydu-bio-sections{direction:rtl;padding:12px 5px 45px}
.erydu-bio-card{border:1px solid #d2e4da;border-radius:18px;margin:14px 0;padding:18px;background:#fff;overflow-wrap:anywhere}
.erydu-bio-card h2{margin:0 0 10px;color:#1f544b;font:700 18px/1.8 Rubik,Tahoma,sans-serif}
.erydu-bio-card[data-role=question]{border-right:5px solid #c68014;background:#fffcf4}
.erydu-bio-card[data-role=diagram]{border-right:5px solid #3e9ad8}
.erydu-bio-card[data-role=note]{background:#f2f8f5}
.erydu-bio-card .db-host{padding:0;border:0;box-shadow:none}
.erydu-bio-card .db-paragraph{margin:0;white-space:pre-line;line-height:2}
''';
