import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import '../../../../../widgets/db/db.dart';

/// Renders `type: 'paragraph'` blocks.
/// Content is a list of spans: [{type:'text', text:'...'}]
/// Supports **bold** and _italic_ inline markers.
class ParagraphBlock extends StatelessWidget {
  const ParagraphBlock({super.key, required this.payload, required this.rtl});
  final Map<String, dynamic> payload;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final text = _extractText(payload);
    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x1,
        vertical: DbSpace.x1,
      ),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: RichText(
          textAlign: rtl ? TextAlign.right : TextAlign.left,
          text: _buildSpans(text, c),
        ),
      ),
    );
  }

  String _extractText(Map<String, dynamic> p) {
    // Shape A: content: [{type:'text', text:'...'}]
    final content = p['content'];
    if (content is List) {
      return content
          .whereType<Map>()
          .map((s) => (s['text'] ?? '').toString())
          .join();
    }
    // Shape B: text: '...'
    if (p['text'] is String) return p['text'] as String;
    return '';
  }

  TextSpan _buildSpans(String raw, DbColors c) {
    // Simple **bold** and _italic_ support
    final baseStyle = DbType.bodyLg.copyWith(
      color: c.text,
      height: 1.55,
    );

    final spans = <InlineSpan>[];
    final regex = RegExp(r'\*\*(.+?)\*\*|_(.+?)_');
    int cursor = 0;

    for (final match in regex.allMatches(raw)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: raw.substring(cursor, match.start)));
      }
      if (match.group(1) != null) {
        spans.add(TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ));
      } else if (match.group(2) != null) {
        spans.add(TextSpan(
          text: match.group(2),
          style: const TextStyle(fontStyle: FontStyle.italic),
        ));
      }
      cursor = match.end;
    }
    if (cursor < raw.length) {
      spans.add(TextSpan(text: raw.substring(cursor)));
    }

    return TextSpan(style: baseStyle, children: spans);
  }
}
