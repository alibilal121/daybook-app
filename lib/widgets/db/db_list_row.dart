import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import '../../theme/tokens.dart';

class DbListRow extends StatelessWidget {
  const DbListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.trailing,
    this.onTap,
    this.dense = false,
  });

  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: DbSpace.x4,
        vertical: dense ? DbSpace.x3 : DbSpace.x4,
      ),
      child: Row(
        children: [
          if (leadingIcon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rMd,
              ),
              alignment: Alignment.center,
              child:
                  EryduSymbol(icon: leadingIcon!, size: 29, color: c.textMuted),
            ),
            const SizedBox(width: DbSpace.x3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: DbType.title.copyWith(color: c.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: DbType.caption.copyWith(color: c.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: DbSpace.x3),
            trailing!,
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}
