import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import '../../theme/tokens.dart';
import 'db_button.dart';

class DbEmptyState extends StatelessWidget {
  const DbEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DbSpace.x8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: c.primarySubtle,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: EryduSymbol(icon: icon, size: 46, color: c.primary),
            ),
            const SizedBox(height: DbSpace.x5),
            Text(
              title,
              textAlign: TextAlign.center,
              style: DbType.titleLg.copyWith(color: c.text),
            ),
            if (body != null) ...[
              const SizedBox(height: DbSpace.x2),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: DbType.body.copyWith(color: c.textMuted),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: DbSpace.x5),
              DbButton(
                label: actionLabel!,
                onPressed: onAction,
                variant: DbButtonVariant.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
