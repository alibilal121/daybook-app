import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../widgets/db/db.dart';

/// Renders `custom.callout`.
///
/// Reads the `kind` field the editor writes (`info` / `tip` / `warning` /
/// `danger` / `success`), so the color is meaningful instead of always blue.
/// The accent bar sits on the left in LTR and on the right in RTL.
class CalloutBlock extends StatelessWidget {
  const CalloutBlock({super.key, required this.payload, required this.rtl});
  final Map<String, dynamic> payload;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final p = payload;
    final text = _textOf(p);
    final title = (p['title'] ?? '').toString().trim();
    final kind = _kindOf(p);
    final tone = _toneFor(kind, c);
    final icon = _iconFor(kind);

    if (title.isEmpty && text.isEmpty) return const SizedBox.shrink();

    final accentSide = rtl ? BorderSide(
      color: tone,
      width: 4,
    ) : BorderSide(color: tone, width: 4);

    return Container(
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: DbRadius.rLg,
        border: Border(
          left:  rtl ? BorderSide.none : accentSide,
          right: rtl ? accentSide      : BorderSide.none,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tone, size: 20),
          const SizedBox(width: DbSpace.x2 + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title.isNotEmpty) ...[
                  Text(
                    title,
                    style: DbType.title.copyWith(
                      color: tone,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  if (text.isNotEmpty) const SizedBox(height: 4),
                ],
                if (text.isNotEmpty)
                  Text(
                    text,
                    style: DbType.body.copyWith(
                      color: c.text,
                      height: 1.55,
                      fontSize: 13.5,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _textOf(Map<String, dynamic> p) {
    final content = p['content'];
    if (content is List) {
      return content
          .whereType<Map>()
          .map((s) => (s['text'] ?? '').toString())
          .join()
          .trim();
    }
    return (p['text'] ?? p['body'] ?? p['content'] ?? '').toString().trim();
  }

  String _kindOf(Map<String, dynamic> p) {
    final raw = (p['kind'] ?? p['variant'] ?? p['tone'] ?? p['type'] ?? 'info')
        .toString()
        .toLowerCase()
        .trim();
    const aliases = <String, String>{
      'note': 'info',
      'hint': 'tip',
      'warn': 'warning',
      'caution': 'warning',
      'error': 'danger',
      'important': 'danger',
    };
    return aliases[raw] ?? raw;
  }

  Color _toneFor(String kind, DbColors c) {
    switch (kind) {
      case 'tip':     return c.primary;
      case 'success': return c.success;
      case 'warning': return c.warning;
      case 'danger':  return c.danger;
      case 'info':
      default:        return c.info;
    }
  }

  IconData _iconFor(String kind) {
    switch (kind) {
      case 'tip':     return LucideIcons.lightbulb;
      case 'success': return LucideIcons.checkCircle;
      case 'warning': return LucideIcons.triangleAlert;
      case 'danger':  return LucideIcons.circleAlert;
      case 'info':
      default:        return LucideIcons.info;
    }
  }
}
