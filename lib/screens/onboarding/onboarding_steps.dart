import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../features/school/screens/study_level_sheet.dart';
import '../../models/course.dart';
import '../../providers/learning_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/brand/brand.dart';
import '../../widgets/db/db.dart';
import 'onboarding_choices.dart';

bool _isAr(BuildContext context) =>
    context.watch<LocaleProvider>().locale.languageCode == 'ar';

/// Shared frame for the choice steps: back button, progress bar, skip, title,
/// scrolling content and a pinned primary button.
class OnboardingStepScaffold extends StatelessWidget {
  const OnboardingStepScaffold({
    super.key,
    this.stepIndex,
    this.stepCount,
    required this.title,
    this.subtitle,
    required this.child,
    required this.primaryLabel,
    required this.onPrimary,
    this.onBack,
    this.onSkip,
    this.loading = false,
    this.header,
  });

  /// 0-based position among the steps; the progress bar is hidden when null.
  final int? stepIndex;
  final int? stepCount;
  final String title;
  final String? subtitle;
  final Widget child;
  final String primaryLabel;

  /// `null` disables the primary button (nothing chosen yet).
  final VoidCallback? onPrimary;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final bool loading;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isAr = _isAr(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                  DbSpace.x2, DbSpace.x2, DbSpace.x2, 0),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: onBack == null
                        ? null
                        : IconButton(
                            onPressed: onBack,
                            tooltip: isAr ? 'رجوع' : 'Back',
                            icon: Icon(
                              isAr
                                  ? LucideIcons.chevronRight
                                  : LucideIcons.chevronLeft,
                              color: c.textMuted,
                            ),
                          ),
                  ),
                  Expanded(
                    child: (stepIndex == null || stepCount == null)
                        ? const SizedBox.shrink()
                        : ClipRRect(
                            borderRadius: DbRadius.rPill,
                            child: LinearProgressIndicator(
                              value: (stepIndex! + 1) / stepCount!,
                              minHeight: 8,
                              backgroundColor: c.border,
                              valueColor: AlwaysStoppedAnimation(c.primary),
                            ),
                          ),
                  ),
                  SizedBox(
                    width: 72,
                    child: onSkip == null
                        ? null
                        : TextButton(
                            onPressed: onSkip,
                            child: Text(
                              isAr ? 'تخطي' : 'Skip',
                              style: DbType.body.copyWith(
                                color: c.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    DbSpace.x6, DbSpace.x6, DbSpace.x6, DbSpace.x4),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (header != null) ...[
                          Center(child: header!),
                          const SizedBox(height: DbSpace.x5),
                        ],
                        Text(
                          title,
                          style: DbType.display
                              .copyWith(color: c.text, fontSize: 26),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: DbSpace.x2),
                          Text(
                            subtitle!,
                            style:
                                DbType.bodyLg.copyWith(color: c.textMuted),
                          ),
                        ],
                        const SizedBox(height: DbSpace.x6),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x6, 0, DbSpace.x6, DbSpace.x6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: DbButton(
                  label: primaryLabel,
                  onPressed: onPrimary,
                  loading: loading,
                  size: DbButtonSize.lg,
                  expand: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tappable choice: leading emoji/icon, title, optional subtitle/badge.
class OnboardingOption extends StatelessWidget {
  const OnboardingOption({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.badge,
    required this.selected,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x3),
      child: Semantics(
        button: true,
        selected: selected,
        label: title,
        child: InkWell(
          onTap: onTap,
          borderRadius: DbRadius.rXl,
          child: AnimatedContainer(
            duration: DbMotion.base,
            curve: DbMotion.easeOut,
            padding: const EdgeInsets.all(DbSpace.x4),
            decoration: BoxDecoration(
              color: selected ? c.primarySubtle : c.surface,
              borderRadius: DbRadius.rXl,
              border: Border.all(
                color: selected ? c.primary : c.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 44, child: Center(child: leading)),
                const SizedBox(width: DbSpace.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: DbType.titleLg
                            .copyWith(color: c.text, fontSize: 16),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: DbType.body.copyWith(color: c.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: DbSpace.x2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: DbSpace.x2, vertical: 2),
                    decoration: BoxDecoration(
                      color: c.surfaceAlt,
                      borderRadius: DbRadius.rPill,
                    ),
                    child: Text(
                      badge!,
                      style: DbType.body.copyWith(
                        color: c.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: DbSpace.x2),
                Icon(
                  selected ? LucideIcons.check : null,
                  size: 20,
                  color: c.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Step 0: the language of the app ─────────────────────────────────────

class AppLanguageStep extends StatelessWidget {
  const AppLanguageStep({super.key, required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final isAr = locale.locale.languageCode == 'ar';

    return OnboardingStepScaffold(
      header: const AppLogo(variant: AppLogoVariant.mark, size: 64),
      title: isAr ? 'اختر لغة التطبيق' : 'Choose the app language',
      subtitle: isAr
          ? 'ستظهر بها القوائم والأزرار والشرح. يمكنك تغييرها لاحقًا من الإعدادات.'
          : 'Menus, buttons and explanations will use it. You can change it later in Settings.',
      primaryLabel: isAr ? 'متابعة' : 'Continue',
      onPrimary: onNext,
      child: Column(
        children: [
          for (final l in locale.languages)
            OnboardingOption(
              leading: Text(l.flag, style: const TextStyle(fontSize: 30)),
              title: l.nativeName.isEmpty ? l.name : l.nativeName,
              subtitle: l.name == l.nativeName ? null : l.name,
              selected: locale.current.code == l.code,
              onTap: () => context.read<LocaleProvider>().setLanguage(l.code),
            ),
        ],
      ),
    );
  }
}

// ── Step 1: what do you want to do? ─────────────────────────────────────

class PurposeStep extends StatelessWidget {
  const PurposeStep({
    super.key,
    required this.stepIndex,
    required this.stepCount,
    required this.choices,
    required this.onChanged,
    required this.onNext,
    required this.onSkip,
  });

  final int stepIndex;
  final int stepCount;
  final OnboardingChoices choices;
  final VoidCallback onChanged;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final c = DbColors.of(context);
    final name = context.read<AuthProvider>().user?.username ?? '';
    final greeting = name.isEmpty
        ? (isAr ? 'أهلًا بك!' : 'Welcome!')
        : (isAr ? 'أهلًا $name!' : 'Welcome, $name!');

    final options = <(OnboardingPurpose, String, String)>[
      (
        OnboardingPurpose.languages,
        isAr ? 'أتعلم لغة' : 'Learn a language',
        isAr
            ? 'دورات ودروس ومفردات ومحادثة'
            : 'Courses, lessons, vocabulary and speaking',
      ),
      (
        OnboardingPurpose.school,
        isAr ? 'أدرس مناهج المدرسة' : 'Study my school subjects',
        isAr
            ? 'دروس وكتب وامتحانات لصفك الدراسي'
            : 'Lessons, books and exams for my grade',
      ),
      (
        OnboardingPurpose.both,
        isAr ? 'الاثنان معًا' : 'Both',
        isAr
            ? 'لغة جديدة إلى جانب دراستي'
            : 'A new language next to my school work',
      ),
    ];

    return OnboardingStepScaffold(
      stepIndex: stepIndex,
      stepCount: stepCount,
      header: const AppLogo(variant: AppLogoVariant.mark, size: 64),
      title: greeting,
      subtitle: isAr
          ? 'ماذا تريد أن تفعل هنا؟ يمكنك تغيير ذلك لاحقًا.'
          : 'What would you like to do here? You can change this later.',
      primaryLabel: isAr ? 'متابعة' : 'Continue',
      onPrimary: choices.purpose == null ? null : onNext,
      onSkip: onSkip,
      child: Column(
        children: [
          for (final o in options)
            OnboardingOption(
              leading: Icon(onboardingPurposeIcons[o.$1],
                  size: 28, color: c.primary),
              title: o.$2,
              subtitle: o.$3,
              selected: choices.purpose == o.$1,
              onTap: () {
                choices.purpose = o.$1;
                onChanged();
              },
            ),
        ],
      ),
    );
  }
}

// ── Step 2: which language? ─────────────────────────────────────────────

class LanguageStep extends StatefulWidget {
  const LanguageStep({
    super.key,
    required this.stepIndex,
    required this.stepCount,
    required this.choices,
    required this.onChanged,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
  });

  final int stepIndex;
  final int stepCount;
  final OnboardingChoices choices;
  final VoidCallback onChanged;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  @override
  State<LanguageStep> createState() => _LanguageStepState();
}

class _LanguageStepState extends State<LanguageStep> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    await context.read<LearningProvider>().loadCourses(force: true);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  List<String> _languages(List<Course> courses) {
    final out = <String>[];
    for (final c in courses) {
      final lang = c.language.trim();
      if (lang.isNotEmpty && !out.contains(lang)) out.add(lang);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final c = DbColors.of(context);
    final languages = _languages(context.watch<LearningProvider>().courses);

    Widget body;
    if (_loading) {
      body = const DbListSkeleton(rows: 5, showAvatar: false);
    } else if (languages.isEmpty) {
      body = DbEmptyState(
        icon: LucideIcons.cloudOff,
        title: isAr ? 'تعذّر تحميل اللغات' : "Couldn't load the languages",
        body: isAr
            ? 'تحقق من الاتصال وحاول مرة أخرى، أو تخطَّ هذه الخطوة.'
            : 'Check your connection and try again, or skip this step.',
        actionLabel: isAr ? 'إعادة المحاولة' : 'Retry',
        onAction: _load,
      );
    } else {
      body = Column(
        children: [
          for (final lang in languages)
            OnboardingOption(
              leading: Text(onboardingFlags[lang] ?? '🌍',
                  style: const TextStyle(fontSize: 30)),
              title: isAr ? (onboardingLanguageAr[lang] ?? lang) : lang,
              selected: widget.choices.language == lang,
              onTap: () {
                widget.choices.language = lang;
                widget.onChanged();
              },
            ),
        ],
      );
    }

    return OnboardingStepScaffold(
      stepIndex: widget.stepIndex,
      stepCount: widget.stepCount,
      title: isAr ? 'ما اللغة التي تريد تعلمها؟' : 'Which language do you want to learn?',
      subtitle: isAr
          ? 'اختر لغة واحدة الآن، ويمكنك إضافة غيرها لاحقًا.'
          : 'Pick one for now. You can add more later.',
      primaryLabel: isAr ? 'متابعة' : 'Continue',
      onPrimary: widget.choices.language == null || _loading
          ? null
          : widget.onNext,
      onBack: widget.onBack,
      onSkip: widget.onSkip,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: c.text),
        child: body,
      ),
    );
  }
}

// ── Step 3: how much do you know? ───────────────────────────────────────

class LevelStep extends StatelessWidget {
  const LevelStep({
    super.key,
    required this.stepIndex,
    required this.stepCount,
    required this.choices,
    required this.onChanged,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
    required this.saving,
  });

  final int stepIndex;
  final int stepCount;
  final OnboardingChoices choices;
  final VoidCallback onChanged;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  /// True while the language and level are being saved.
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final lang = choices.language ?? '';
    final langName = isAr ? (onboardingLanguageAr[lang] ?? lang) : lang;

    return OnboardingStepScaffold(
      stepIndex: stepIndex,
      stepCount: stepCount,
      title: isAr
          ? 'ما مستواك في $langName؟'
          : 'How much $langName do you know?',
      subtitle: isAr
          ? 'سنبدأ بالدورة المناسبة لك. لا تقلق، يمكنك تغيير المستوى في أي وقت.'
          : "We'll start you on the right course. Don't worry, you can change this any time.",
      primaryLabel: isAr ? 'متابعة' : 'Continue',
      onPrimary: choices.level == null ? null : onNext,
      loading: saving,
      onBack: saving ? null : onBack,
      onSkip: saving ? null : onSkip,
      child: Column(
        children: [
          for (final l in LearnLevel.all)
            OnboardingOption(
              leading: Text(l.emoji, style: const TextStyle(fontSize: 30)),
              title: isAr ? l.titleAr : l.titleEn,
              subtitle: isAr ? l.subAr : l.subEn,
              badge: l.cefr,
              selected: choices.level?.id == l.id,
              onTap: () {
                choices.level = l;
                onChanged();
              },
            ),
        ],
      ),
    );
  }
}

// ── Step 4: school grade ────────────────────────────────────────────────

class SchoolStep extends StatelessWidget {
  const SchoolStep({
    super.key,
    required this.stepIndex,
    required this.stepCount,
    required this.choices,
    required this.onChanged,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
  });

  final int stepIndex;
  final int stepCount;
  final OnboardingChoices choices;
  final VoidCallback onChanged;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  Future<void> _pick(BuildContext context) async {
    // The same grade / branch screen used in Profile > Study level.
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const StudyLevelSheet()),
    );
    if (saved == true) {
      choices.schoolSaved = true;
      onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final c = DbColors.of(context);
    final done = choices.schoolSaved;

    return OnboardingStepScaffold(
      stepIndex: stepIndex,
      stepCount: stepCount,
      title: isAr ? 'في أي صف تدرس؟' : 'Which grade are you in?',
      subtitle: isAr
          ? 'سنعرض لك كتب ودروس وامتحانات صفك. يمكنك تغيير ذلك من الملف الشخصي.'
          : "We'll show the books, lessons and exams for your grade. You can change it later in your profile.",
      primaryLabel: isAr ? 'متابعة' : 'Continue',
      onPrimary: done ? onNext : null,
      onBack: onBack,
      onSkip: onSkip,
      child: DbCard(
        padding: const EdgeInsets.all(DbSpace.x6),
        child: Column(
          children: [
            Icon(
              done ? LucideIcons.check : LucideIcons.graduationCap,
              size: 44,
              color: done ? c.success : c.primary,
            ),
            const SizedBox(height: DbSpace.x3),
            Text(
              done
                  ? (isAr ? 'تم حفظ صفك الدراسي' : 'Your grade is saved')
                  : (isAr ? 'اختر صفك الدراسي' : 'Choose your grade'),
              textAlign: TextAlign.center,
              style: DbType.titleLg.copyWith(color: c.text),
            ),
            const SizedBox(height: DbSpace.x4),
            DbButton(
              label: done
                  ? (isAr ? 'تغيير الصف' : 'Change grade')
                  : (isAr ? 'اختيار الصف' : 'Choose grade'),
              variant:
                  done ? DbButtonVariant.secondary : DbButtonVariant.primary,
              onPressed: () => _pick(context),
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}
