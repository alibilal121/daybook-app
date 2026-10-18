import '../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../widgets/brand/brand.dart';
import '../../widgets/db/db.dart';

/// First-run product tour shown to brand-new users, before `DailyGoalScreen`.
///
/// A swipeable carousel that orients a new user to the app's major feature
/// areas (Home, Learn/School, the Adventure game, Chat/social) before we
/// ask them to configure anything. Skippable at any point.
///
/// This screen never reads or writes `PrefsProvider` — it only calls
/// [onFinished] once the user is done (via "Skip" or the last slide's CTA).
/// `onboardingComplete` is persisted later, by `DailyGoalScreen`, once the
/// *entire* combined onboarding flow finishes. See `onboarding_flow.dart`.
class AppIntroScreen extends StatefulWidget {
  const AppIntroScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<AppIntroScreen> createState() => _AppIntroScreenState();
}

class _AppIntroScreenState extends State<AppIntroScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _slides = <_IntroSlide>[
    _IntroSlide(
      useLogo: true,
      icon: LucideIcons.calendarCheck,
      headlineEn: 'Welcome to Erydu',
      headlineAr: 'مرحبًا بك في دفتر اليوم',
      bodyEn:
          'Your Home tab tracks your daily goal, streak, and progress at a glance.',
      bodyAr:
          'تعرض لك صفحة الرئيسية هدفك اليومي وسلسلة أيامك وتقدمك دفعة واحدة.',
    ),
    _IntroSlide(
      icon: LucideIcons.graduationCap,
      headlineEn: 'Learn & School',
      headlineAr: 'التعلّم والمدرسة',
      bodyEn:
          'Build vocabulary, read stories, and follow structured courses with reviews and mock exams.',
      bodyAr:
          'اكتسب مفردات جديدة، واقرأ قصصًا، وتابع دورات منظمة مع مراجعات واختبارات تجريبية.',
    ),
    _IntroSlide(
      icon: LucideIcons.compass,
      headlineEn: 'Play the Adventure',
      headlineAr: 'خُض المغامرة',
      bodyEn:
          'Explore a game world, complete quests, and collect rewards for your inventory and passport as you learn.',
      bodyAr:
          'استكشف عالم اللعبة، وأكمل المهام، واجمع المكافآت لحقيبتك وجواز سفرك أثناء التعلم.',
    ),
    _IntroSlide(
      icon: LucideIcons.messageCircle,
      headlineEn: 'Chat & Connect',
      headlineAr: 'الدردشة والتواصل',
      bodyEn:
          'Practice with the chat assistant, add friends, and see what the community is learning.',
      bodyAr: 'تدرّب مع مساعد الدردشة، وأضف أصدقاء، وتابع ما يتعلمه المجتمع.',
    ),
    _IntroSlide(
      icon: LucideIcons.partyPopper,
      headlineEn: "You're all set",
      headlineAr: 'أنت جاهز الآن',
      bodyEn: "Next, let's set your daily goal so we can keep you on track.",
      bodyAr: 'بعد ذلك، لنحدد هدفك اليومي لنساعدك على الالتزام.',
    ),
  ];

  bool get _isLast => _page == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      widget.onFinished();
      return;
    }
    _controller.nextPage(duration: DbMotion.base, curve: DbMotion.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const EdgeInsets.only(
                    top: DbSpace.x2, left: DbSpace.x3, right: DbSpace.x3),
                child: TextButton(
                  onPressed: widget.onFinished,
                  child: Text(
                    isAr ? 'تخطي' : context.t('common.skip'),
                    style: DbType.body.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) =>
                    _SlideView(slide: _slides[i], isAr: isAr),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    _Dot(active: i == _page),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x6, 0, DbSpace.x6, DbSpace.x6),
              child: DbButton(
                label: _isLast
                    ? (isAr ? 'ابدأ الآن' : 'Get Started')
                    : (isAr ? 'التالي' : 'Next'),
                onPressed: _next,
                size: DbButtonSize.lg,
                expand: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroSlide {
  const _IntroSlide({
    required this.icon,
    required this.headlineEn,
    required this.headlineAr,
    required this.bodyEn,
    required this.bodyAr,
    this.useLogo = false,
  });

  final IconData icon;
  final String headlineEn;
  final String headlineAr;
  final String bodyEn;
  final String bodyAr;

  /// First slide shows the brand mark instead of a feature icon.
  final bool useLogo;
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.isAr});

  final _IntroSlide slide;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: DbSpace.x8),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery.of(context).size.height * 0.5,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: c.primarySubtle,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: slide.useLogo
                    ? const AppLogo(variant: AppLogoVariant.mark, size: 60)
                    : Icon(slide.icon, size: 56, color: c.primary),
              ),
            ),
            const SizedBox(height: DbSpace.x8),
            Text(
              isAr ? slide.headlineAr : slide.headlineEn,
              textAlign: TextAlign.center,
              style: DbType.display.copyWith(color: c.text, fontSize: 24),
            ),
            const SizedBox(height: DbSpace.x3),
            Text(
              isAr ? slide.bodyAr : slide.bodyEn,
              textAlign: TextAlign.center,
              style: DbType.bodyLg.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return AnimatedContainer(
      duration: DbMotion.base,
      curve: DbMotion.easeOut,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: active ? 22 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: active ? c.primary : c.border,
        borderRadius: DbRadius.rPill,
      ),
    );
  }
}
