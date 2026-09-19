import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';

class SpeakingSubmittedScreen extends StatelessWidget {
  const SpeakingSubmittedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🎤', style: TextStyle(fontSize: 80)),
                  const SizedBox(height: 20),
                  Text(
                    'Submitted!',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your recording is in the review queue. '
                    'You\'ll get XP once it\'s scored.',
                    textAlign: TextAlign.center,
                    style: AppText.body(p.slate),
                  ),
                  const SizedBox(height: 40),
                  DuoButton(
                    label: 'Back to speaking',
                    onPressed: () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/speaking',
                        (route) => route.isFirst,
                      );
                    },
                    variant: DuoButtonVariant.super_,
                    size: DuoButtonSize.lg,
                    fullWidth: true,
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
