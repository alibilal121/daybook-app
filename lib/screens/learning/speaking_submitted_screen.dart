import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db.dart';

class SpeakingSubmittedScreen extends StatelessWidget {
  const SpeakingSubmittedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(DbSpace.x8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🎤', style: TextStyle(fontSize: 80)),
                  const SizedBox(height: DbSpace.x5),
                  Text(
                    'Submitted!',
                    style: DbType.display.copyWith(color: c.text, fontSize: 32),
                  ),
                  const SizedBox(height: DbSpace.x3),
                  Text(
                    'Your recording is in the review queue. '
                    'You\'ll get XP once it\'s scored.',
                    textAlign: TextAlign.center,
                    style: DbType.body.copyWith(color: c.textMuted),
                  ),
                  const SizedBox(height: DbSpace.x10),
                  DbButton(
                    label: 'Back to speaking',
                    onPressed: () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/speaking',
                        (route) => route.isFirst,
                      );
                    },
                    variant: DbButtonVariant.primary,
                    size: DbButtonSize.lg,
                    expand: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
