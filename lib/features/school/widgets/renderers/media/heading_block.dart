import 'package:flutter/material.dart';
import '../../../../../widgets/db/db.dart';

/// Renders `type: 'heading'` blocks. Level 1–6.
class HeadingBlock extends StatelessWidget {
  const HeadingBlock({super.key, required this.payload, required this.rtl});
  final Map<String, dynamic> payload;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final level = (payload['level'] as num?)?.toInt() ?? 2;
    final text = _extractText(payload);
    if (text.isEmpty) return const SizedBox.shrink();

    final sizes = {1: 28.0, 2: 22.0, 3: 18.0, 4: 16.0, 5: 15.0, 6: 14.0};
    final size = sizes[level.clamp(1, 6)] ?? 18.0;

    return Padding(
      padding: EdgeInsets.only(
        top: DbSpace.x3,
        bottom: DbSpace.x1 + 2,
      ),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Text(
          text,
          textAlign: rtl ? TextAlign.right : TextAlign.left,
          style: DbType.titleLg.copyWith(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: c.text,
            height: 1.3,
          ),
        ),
      ),
    );
  }

  String _extractText(Map<String, dynamic> p) {
    final content = p['content'];
    if (content is List) {
      return content
          .whereType<Map>()
          .map((s) => (s['text'] ?? '').toString())
          .join();
    }
    if (p['text'] is String) return p['text'] as String;
    return '';
  }
}
