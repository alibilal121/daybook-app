import 'package:flutter/material.dart';
import '../../core/i18n/l10n.dart';
import '../../theme/app_theme.dart';
import 'duo_button.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('😕', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.body(p.slate),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              DuoButton(
                label: context.t('common.retry'),
                onPressed: onRetry,
                variant: DuoButtonVariant.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
