import 'package:flutter/material.dart';
import '../../theme/tokens.dart';

class DbSectionHeader extends StatelessWidget {
  const DbSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DbSpace.x1, DbSpace.x5, DbSpace.x1, DbSpace.x3,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: DbType.title.copyWith(
                color: c.text,
                fontSize: 14,
                letterSpacing: -0.1,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x2),
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                actionLabel!,
                style: DbType.caption.copyWith(
                  color: c.primary, fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
