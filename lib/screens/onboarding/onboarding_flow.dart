import 'package:flutter/material.dart';

import 'app_intro_screen.dart';
import 'daily_goal_screen.dart';
import 'setup_screen.dart';

/// Combined first-run onboarding flow for brand-new users:
/// `AppIntroScreen` (feature tour), `SetupScreen` (language, school status,
/// level, weekly word goal), then `DailyGoalScreen`.
///
/// This widget only tracks *local* UI state (`_introDone`) — it never reads
/// or writes `PrefsProvider`. `onboardingComplete` is persisted exactly
/// once, at the very end of the flow, inside `DailyGoalScreen._save()`.
/// That keeps the existing `PrefsProvider.needsOnboarding` gate in
/// `app.dart` as the single source of truth: a user who backgrounds the app
/// mid-intro (before ever reaching the goal screen) will see this whole
/// flow again next launch, which is the correct, conservative behavior for
/// an onboarding gate — and an existing user who already has
/// `onboardingComplete == true` never reaches this widget at all.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  bool _introDone = false;
  bool _setupDone = false;

  @override
  Widget build(BuildContext context) {
    if (!_introDone) {
      return AppIntroScreen(
        onFinished: () => setState(() => _introDone = true),
      );
    }
    if (!_setupDone) {
      return SetupScreen(onFinished: () => setState(() => _setupDone = true));
    }
    return const DailyGoalScreen();
  }
}
