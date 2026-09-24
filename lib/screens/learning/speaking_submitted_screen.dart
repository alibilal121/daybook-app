import 'package:flutter/material.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:daybook_app/core/i18n/l10n.dart';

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
                    context.t('speaking.submitted'),
                    style: DbType.display.copyWith(color: c.text, fontSize: 32),
                  ),
                  const SizedBox(height: DbSpace.x3),
                  Text(
                    context.t('auto.your_recording_is_in_the_review_queue_youll_get_xp_once_its_'),
                    textAlign: TextAlign.center,
                    style: DbType.body.copyWith(color: c.textMuted),
                  ),
                  const SizedBox(height: DbSpace.x10),
                  DbButton(
                    label: context.t('auto.back_to_speaking'),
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
