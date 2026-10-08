import '../../providers/auto_steps_provider.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'today_goal.dart';
import '../marketplace/discover_books_shelf.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/i18n/l10n.dart';
import '../../features/adventure/services/adventure_api.dart';
import '../../features/school/providers/school_provider.dart';
import '../../features/school/screens/mastery_screen.dart';
import '../../features/school/screens/mock_exam_list_screen.dart';
import '../../features/school/screens/review_screen.dart';
import '../../providers/gamification_provider.dart';
import '../../providers/league_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/practice_provider.dart';
import '../../widgets/db/db.dart';
import '../../widgets/daybook_ui/daybook_ui.dart';
import '../../widgets/gamification/streak_repair_banner.dart';
import '../../widgets/gamification/streak_wager_card.dart';
import '../gamification/league_screen.dart';
import '../learning/mistakes_review_screen.dart';
import '../learning/vocab_review_screen.dart';
import '../library/chapter_reader_screen.dart';
import '../marketplace/marketplace_api.dart';
import '../marketplace/widgets/book_card.dart';
import '../onboarding/daily_goal_screen.dart';
import '../../widgets/daybook_ui/day_skeletons.dart';

part 'today_extras.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Today (Home tab) — "what should I do now?"
//
// Order = priority for a learner:
//   1. Greeting + streak / gems / hearts
//   2. Up next — ONE main action (language lesson or school lesson), the
//      other one small underneath
//   3. Today — daily goal ring (tap to change goal) + daily quests
//   4. Due for review — words · school skills · mistakes (hidden if 0)
//   5. Exam prep — mock exams + weakest skill (school students only)
//   6. Your day — water (one-tap +1), steps, meds, today's focus
//   7. League — rank this week, XP to pass the next person
//   8. Explore — "Try today" daily pick + 4 shortcuts
//   9. Keep exploring — Adventure progress + your library books
//  10. Friends' activity
//
// Cards 3–9 load their own data from existing providers and hide
// themselves when there's nothing to show, so /home-summary is untouched.
// ═══════════════════════════════════════════════════════════════════════════

const double _kGap = 18;

class TodayTab extends StatefulWidget {
  const TodayTab({super.key, required this.onNavigate});
  final ValueChanged<String> onNavigate;
  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  Map<String, dynamic>? _data;
  Map<String, dynamic>? _schoolContinue;
  bool _loading = true;
  bool _error = false;

  /// Bumped on pull-to-refresh so the self-loading cards refetch too.
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final firstLoad = _data == null;
    if (firstLoad) {
      setState(() {
        _loading = true;
        _error = false;
      });
    }

    final api = context.read<ApiClient>();
    String lang = 'en';
    try {
      final l = context.read<LocaleProvider>().locale.languageCode;
      if (l.isNotEmpty) lang = l;
    } catch (_) {}

    // Two attempts: cold-boot races (auth header, provider init, rate limiter)
    // resolve within a few hundred ms.
    Object? lastError;
    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        final r = await api.get('/home-summary');
        final raw = r.data;

        Map<String, dynamic>? school;
        try {
          final sr = await api.get('/school/continue-lesson?lang=$lang');
          if (sr.data is Map) {
            school = Map<String, dynamic>.from(sr.data as Map);
          }
        } catch (e) {
          debugPrint('[TodayTab] school continue failed: $e');
        }

        if (!mounted) return;
        setState(() {
          _data = raw is Map ? Map<String, dynamic>.from(raw) : null;
          _schoolContinue = school;
          _loading = false;
          _error = false;
        });
        return;
      } catch (e) {
        lastError = e;
        debugPrint(
            '[TodayTab] /home-summary attempt ${attempt + 1} failed: $e');
        if (attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 700));
          if (!mounted) return;
        }
      }
    }

    if (!mounted) return;
    debugPrint('[TodayTab] giving up after retries: $lastError');
    setState(() {
      _loading = false;
      _error = firstLoad; // failed refresh keeps the old data on screen
    });
  }

  Future<void> _refresh() async {
    setState(() => _tick++);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (_loading) {
      child = const _TodayLoading(key: ValueKey('loading'));
    } else if (_error || _data == null) {
      child = _TodayError(key: const ValueKey('error'), onRetry: _load);
    } else {
      child = RefreshIndicator(
        key: const ValueKey('body'),
        onRefresh: _refresh,
        edgeOffset: 8,
        child: _TodayBody(
          data: _data!,
          schoolContinue: _schoolContinue,
          onNavigate: widget.onNavigate,
          tick: _tick,
          onReload: _load,
        ),
      );
    }
    return AnimatedSwitcher(
      duration: DbMotion.base,
      switchInCurve: DbMotion.easeOut,
      switchOutCurve: DbMotion.easeIn,
      child: child,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════

class _TodayBody extends StatelessWidget {
  const _TodayBody({
    required this.data,
    this.schoolContinue,
    required this.onNavigate,
    required this.tick,
    required this.onReload,
  });
  final Map<String, dynamic> data;
  final Map<String, dynamic>? schoolContinue;
  final ValueChanged<String> onNavigate;
  final int tick;
  final Future<void> Function() onReload;

  Map<String, dynamic> get progress =>
      Map<String, dynamic>.from(data['progress'] ?? const {});
  Map<String, dynamic> get goal =>
      Map<String, dynamic>.from(data['goal'] ?? const {});
  List get feed => (data['feed'] as List?) ?? const [];
  Map<String, dynamic>? get continueLesson {
    final c = data['continueLesson'];
    return c is Map ? Map<String, dynamic>.from(c) : null;
  }

  int get pendingRequests => dayInt(data['pendingRequests']);

  bool get _showSchool {
    final kind = schoolContinue?['kind']?.toString();
    return schoolContinue != null &&
        kind != 'not_enrolled' &&
        kind != 'all_complete';
  }

  @override
  Widget build(BuildContext context) {
    // Up next: a lesson already in progress wins; otherwise school first
    // (ministerial-exam prep is the core promise for school students).
    final lang =
    continueLesson == null ? null : _Next.language(context, continueLesson!);
    final school =
    _showSchool ? _Next.school(context, schoolContinue!) : null;
    final langInProgress = (lang?.progress ?? 0) > 0;
    final primary = langInProgress ? lang : (school ?? lang);
    final secondary = primary == lang ? school : lang;

    return DayPage(
      maxWidth: 760,
      gap: 0, // cards add their own top gap so hidden ones leave no hole
      sections: [
        _Header(progress: progress, onNavigate: onNavigate),
        const Padding(
          padding: EdgeInsets.only(top: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [StreakRepairBanner(), StreakWagerCard()],
          ),
        ),
        if (primary != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _UpNextHero(next: primary),
              if (secondary != null) ...[
                const SizedBox(height: 10),
                _UpNextRow(next: secondary),
              ],
            ],
          ),
        _ContinueReadingCard(tick: tick),
        _ReviewCard(tick: tick, onNavigate: onNavigate),
        _ExamCard(tick: tick),
        _Gap(
          child: _Shortcuts(
            pendingRequests: pendingRequests,
            onNavigate: onNavigate,
          ),
        ),
        _KeepExploring(tick: tick, onNavigate: onNavigate),
        _TodayCard(goal: goal, tick: tick, onGoalChanged: onReload),
        _YourDayCard(tick: tick, onNavigate: onNavigate),
        _LeagueCard(tick: tick),
        _Gap(child: _FriendsActivity(items: feed)),
        _Gap(child: _CalmFooter()),
      ],
    );
  }
}

class _CalmFooter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.leaf, size: 14, color: c.textMuted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              dayTrAr(context, 'today.calm.footer', 'A little better, a little further. At your own pace.',
                  'أفضل قليلًا، وأبعد قليلًا. بوتيرتك.'),
              textAlign: TextAlign.center,
              style: DbType.caption.copyWith(color: c.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard space above a section (sections decide themselves whether to
/// render, so the gap lives with them).
class _Gap extends StatelessWidget {
  const _Gap({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(top: _kGap), child: child);
}

// ── Header ───────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.progress, required this.onNavigate});
  final Map<String, dynamic> progress;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? dayTr(context, 'today.goodMorning', 'Good morning')
        : hour < 18
        ? dayTr(context, 'today.goodAfternoon', 'Good afternoon')
        : dayTr(context, 'today.goodEvening', 'Good evening');
    final rawName = context.watch<AuthProvider>().user?.username ?? '';
    final name = rawName.trim().split(RegExp(r'\s+')).first;
    final date =
    MaterialLocalizations.of(context).formatFullDate(DateTime.now());

    final streak = dayInt(progress['streak']);
    final gems = dayInt(progress['gems']);
    final hearts = dayInt(progress['hearts']);
    final heartsMax =
    progress['hearts_max'] == null ? 5 : dayInt(progress['hearts_max']);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            date,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.caption.copyWith(
              color: c.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            name.isEmpty ? greeting : '$greeting, $name',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: DbType.heading.copyWith(
              color: c.text,
              fontSize: 27,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatPill(
                icon: LucideIcons.flame,
                tint: DayTone.orange,
                text: '$streak',
                semantic: context.t('game.streak'),
                onTap: () => onNavigate('/profile'),
              ),
              _StatPill(
                icon: LucideIcons.gem,
                tint: DayTone.blue,
                text: dayCompact(gems),
                semantic: context.t('game.gems'),
                onTap: () => Navigator.pushNamed(context, DayDest.shop.route),
              ),
              _StatPill(
                icon: LucideIcons.heart,
                tint: DayTone.red,
                text: '$hearts/$heartsMax',
                semantic: context.t('game.hearts'),
                onTap: () => Navigator.pushNamed(context, DayDest.shop.route),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.tint,
    required this.text,
    required this.semantic,
    required this.onTap,
  });
  final IconData icon;
  final Color tint;
  final String text;
  final String semantic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Semantics(
      button: true,
      label: '$semantic $text',
      child: DayPressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: tint),
              const SizedBox(width: 6),
              Text(
                text,
                style: DbType.body.copyWith(
                  color: c.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Up next ──────────────────────────────────────────────────────────────

class _Next {
  const _Next({
    required this.eyebrow,
    required this.title,
    required this.icon,
    required this.tint,
    this.subtitle,
    this.progress,
    this.onTap,
  });
  final String eyebrow;
  final String title;
  final String? subtitle;
  final double? progress;
  final IconData icon;
  final Color tint;
  final void Function(BuildContext)? onTap;

  factory _Next.language(BuildContext context, Map<String, dynamic> l) {
    final title =
    (l['title'] ?? l['name'] ?? context.t('auto.continue_learning'))
        .toString();
    final id = l['id']?.toString();
    return _Next(
      eyebrow: dayTr(context, 'today.continue', 'Continue'),
      title: title,
      subtitle: l['courseName']?.toString(),
      progress: ((l['progress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      icon: LucideIcons.languages,
      tint: DbColors.of(context).primary,
      onTap: id == null
          ? null
          : (ctx) => Navigator.pushNamed(
        ctx,
        '/lessons',
        arguments: {'lessonId': id, 'lessonTitle': title},
      ),
    );
  }

  factory _Next.school(BuildContext context, Map<String, dynamic> d) {
    final id = d['lesson_id']?.toString();
    final subject = d['subject_name']?.toString();
    return _Next(
      eyebrow: [
        dayTr(context, 'today.continueSchool', 'Continue school'),
        if (subject != null && subject.isNotEmpty) subject,
      ].join(' · '),
      title: (d['lesson_title'] ??
          d['lessonTitle'] ??
          context.t('auto.continue_lesson'))
          .toString(),
      subtitle: d['unit_title']?.toString(),
      icon: LucideIcons.graduationCap,
      tint: dayParseHex(d['subject_color']?.toString()) ?? DayTone.blue,
      onTap: id == null
          ? null
          : (ctx) => Navigator.pushNamed(ctx, '/school/lessons/$id'),
    );
  }
}

class _UpNextHero extends StatelessWidget {
  const _UpNextHero({required this.next});
  final _Next next;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    const white = Colors.white;
    final p = next.progress ?? 0;

    return Padding(
      padding: const EdgeInsets.only(top: _kGap),
      child: DayPressable(
        onTap: next.onTap == null ? null : () => next.onTap!(context),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.primary, Color.lerp(c.primary, c.accent, 0.75)!],
            ),
            boxShadow: [
              BoxShadow(
                color: c.primary.withValues(alpha: 0.30),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -50,
                top: -60,
                child:
                DayBlob(size: 190, color: white.withValues(alpha: 0.12)),
              ),
              Positioned(
                left: -40,
                bottom: -80,
                child:
                DayBlob(size: 170, color: white.withValues(alpha: 0.07)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
                                decoration: BoxDecoration(
                                  color: white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(next.icon, size: 13, color: white),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        next.eyebrow,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: DbType.caption.copyWith(
                                          color: white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                next.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.titleLg.copyWith(
                                  color: white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  height: 1.2,
                                ),
                              ),
                              if (next.subtitle != null &&
                                  next.subtitle!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  next.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DbType.body.copyWith(
                                    color: white.withValues(alpha: 0.78),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Padding(
                            padding:
                            const EdgeInsetsDirectional.only(start: 3),
                            child: Icon(Icons.play_arrow_rounded,
                                size: 32, color: c.primary),
                          ),
                        ),
                      ],
                    ),
                    if (p > 0) ...[
                      const SizedBox(height: 18),
                      DayProgressBar(
                        value: p,
                        track: white.withValues(alpha: 0.22),
                        fill: white,
                        height: 7,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _tx(context, 'today.percentComplete', '{n}% complete',
                            {'n': '${(p * 100).round()}'}),
                        style: DbType.caption.copyWith(
                          color: white.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpNextRow extends StatelessWidget {
  const _UpNextRow({required this.next});
  final _Next next;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DayPressable(
      onTap: next.onTap == null ? null : () => next.onTap!(context),
      child: DaySurface(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            DayIconTile(icon: next.icon, tint: next.tint, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    next.eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(
                      color: next.tint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    next.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.body.copyWith(
                      color: c.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(dayChevron(context), size: 20, color: c.textFaint),
          ],
        ),
      ),
    );
  }
}

// ── Today: daily goal + quests ───────────────────────────────────────────

class _TodayCard extends StatefulWidget {
  const _TodayCard({
    required this.goal,
    required this.tick,
    required this.onGoalChanged,
  });
  final Map<String, dynamic> goal;
  final int tick;
  final Future<void> Function() onGoalChanged;

  @override
  State<_TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<_TodayCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(false));
  }

  @override
  void didUpdateWidget(covariant _TodayCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _fetch(true);
  }

  void _fetch(bool force) {
    if (!mounted) return;
    try {
      context.read<GamificationProvider>().loadQuests(force: force);
    } catch (_) {}
  }

  void _editGoal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DailyGoalScreen(onComplete: widget.onGoalChanged),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final quests = context.watch<GamificationProvider>().quests;
    final goal = TodayGoal.fromJson(widget.goal);
    final done = goal.done;
    final target = goal.target;
    if (target <= 0 && quests.isEmpty) return const SizedBox.shrink();

    final questsDone = quests.where((q) => q.completed).length;
    final shown = quests.take(3).toList();

    return _Gap(
      child: DaySection(
        title: dayTrAr(context, 'home.todayGoal', "Today's intention", 'نيّتك اليوم'),
        eyebrow: dayTrAr(context, 'today.calm.steady', 'Slow & steady', 'على مهل وثبات'),
        child: DaySurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (target > 0)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _editGoal,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _GoalRow(done: done, target: target),
                    ),
                  ),
                ),
              if (target > 0 && shown.isNotEmpty)
                Divider(height: 1, color: c.border),
              if (shown.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 6, 2),
                  child: Row(
                    children: [
                      Text(
                        context.t('auto.daily_quests'),
                        style: DbType.body.copyWith(
                          color: c.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$questsDone/${quests.length}',
                        style: DbType.caption.copyWith(
                          color: c.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(
                            context, DayDest.quests.route),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          context.t('home.viewAll'),
                          style: DbType.body.copyWith(
                            color: c.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final q in shown)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: _QuestRow(
                      icon: q.icon,
                      title: q.title,
                      current: q.currentValue,
                      target: q.targetValue,
                      progress: q.progress,
                      completed: q.completed,
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.done, required this.target});
  final int done;
  final int target;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final pct = (done / target).clamp(0.0, 1.0);
    final remaining = (target - done).clamp(0, target);
    final complete = done >= target;
    final segments = math.min(target, 10);

    return Row(
      children: [
        SizedBox(
          width: 78,
          height: 78,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pct),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.easeOutCubic,
            builder: (_, v, child) => CustomPaint(
              painter: _RingPainter(
                value: v,
                track: c.primary.withValues(alpha: 0.12),
                a: complete ? DayTone.green : c.primary,
                b: complete ? DayTone.teal : c.accent,
              ),
              child: child,
            ),
            child: Center(
              child: complete
                  ? const Icon(LucideIcons.check,
                  size: 28, color: DayTone.green)
                  : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$done',
                    style: DbType.titleLg.copyWith(
                      color: c.text,
                      fontSize: 22,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '/ $target',
                    style: DbType.caption.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('home.todayGoal'),
                      style: DbType.title.copyWith(
                        color: c.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(LucideIcons.pencil, size: 14, color: c.textFaint),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                complete
                    ? context.t('auto.completed_nice_work')
                    : _tx(context, 'today.lessonsLeft',
                    '{n} more lesson(s) to go', {'n': '$remaining'}),
                style: DbType.caption.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < segments; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 300 + i * 80),
                        height: 6,
                        decoration: BoxDecoration(
                          color: i < done
                              ? (complete ? DayTone.green : c.primary)
                              : c.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({
    required this.icon,
    required this.title,
    required this.current,
    required this.target,
    required this.progress,
    required this.completed,
  });
  final String icon;
  final String title;
  final int current;
  final int target;
  final double progress;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final tint = completed ? DayTone.green : DayTone.amber;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Text(icon, style: const TextStyle(fontSize: 17)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.body.copyWith(
                        color: completed ? c.textMuted : c.text,
                        fontWeight: FontWeight.w600,
                        decoration:
                        completed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  completed
                      ? const Icon(LucideIcons.checkCircle,
                      size: 18, color: DayTone.green)
                      : Text(
                    '$current/$target',
                    style: DbType.caption.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              DayProgressBar(
                value: progress,
                track: tint.withValues(alpha: 0.14),
                fill: tint,
                height: 5,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.track,
    required this.a,
    required this.b,
  });
  final double value;
  final Color track;
  final Color a;
  final Color b;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (value <= 0) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [a, b, a],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(
        rect, -math.pi / 2, 2 * math.pi * value.clamp(0.0, 1.0), false, paint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) =>
      o.value != value || o.track != track || o.a != a || o.b != b;
}

// ── Due for review ───────────────────────────────────────────────────────

class _ReviewCard extends StatefulWidget {
  const _ReviewCard({required this.tick, required this.onNavigate});
  final int tick;
  final ValueChanged<String> onNavigate;

  @override
  State<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<_ReviewCard> {
  static const _wordLimit = 20;
  int _words = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(false));
  }

  @override
  void didUpdateWidget(covariant _ReviewCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _fetch(true);
  }

  Future<void> _fetch(bool force) async {
    if (!mounted) return;
    try {
      context.read<PracticeProvider>().loadMistakes(force: force);
    } catch (_) {}
    try {
      final r = await context
          .read<ApiClient>()
          .get('/learning/review/due', queryParams: {'limit': _wordLimit});
      final data = r.data is Map ? r.data as Map : const {};
      final n = (data['cards'] as List?)?.length ?? 0;
      if (mounted) setState(() => _words = n);
    } catch (_) {}
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _fetch(true);
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<SchoolProvider>();
    final mistakes = context.watch<PracticeProvider>().mistakes.length;
    final school = sp.isEnrolled ? sp.reviewDue : 0;
    final total = _words + school + mistakes;
    if (total == 0) return const SizedBox.shrink();

    final rows = <Widget>[
      if (_words > 0)
        _ReviewRow(
          icon: LucideIcons.languages,
          tint: DayTone.indigo,
          title: dayTr(context, 'review.words', 'Words'),
          count: _words >= _wordLimit ? '$_wordLimit+' : '$_words',
          onTap: () => _open(const VocabReviewScreen()),
        ),
      if (school > 0)
        _ReviewRow(
          icon: LucideIcons.calendarClock,
          tint: DayTone.teal,
          title: dayTr(context, 'review.school', 'School skills'),
          count: '$school',
          onTap: () => _open(const ReviewScreen()),
        ),
      if (mistakes > 0)
        _ReviewRow(
          icon: LucideIcons.rotateCcw,
          tint: DayTone.red,
          title: context.t('page.mistakes'),
          count: '$mistakes',
          onTap: () => _open(const MistakesReviewScreen()),
        ),
    ];

    return _Gap(
      child: DaySection(
        title: dayTrAr(context, 'today.reviewDue', 'A little refresher', 'مراجعة خفيفة'),
        eyebrow: dayTrAr(context, 'today.calm.recall', 'Keep it fresh', 'ابقَ منتعشًا'),
        actionLabel: dayTr(context, 'today.reviewAll', 'Review all'),
        onAction: () => widget.onNavigate('/review'),
        child: DayMenuGroup(rows: rows),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.count,
    required this.onTap,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              DayIconTile(icon: icon, tint: tint, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  count,
                  style: DbType.caption.copyWith(
                    color: tint,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(dayChevron(context), size: 18, color: c.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Exam prep (school students) ──────────────────────────────────────────

class _ExamCard extends StatefulWidget {
  const _ExamCard({required this.tick});
  final int tick;

  @override
  State<_ExamCard> createState() => _ExamCardState();
}

class _ExamCardState extends State<_ExamCard> {
  /// Lowest-scoring practiced skill that isn't mastered yet.
  dynamic _weakest;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(false));
  }

  @override
  void didUpdateWidget(covariant _ExamCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _fetch(true);
  }

  Future<void> _fetch(bool force) async {
    if (!mounted) return;
    final sp = context.read<SchoolProvider>();
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      if (force || (sp.curriculum == null && !sp.loading)) {
        final dynamic r = (sp as dynamic).load(lang: lang);
        if (r is Future) await r;
      }
      if (!mounted || !sp.isEnrolled) return;
      final rows = await sp.loadMastery(lang);
      final candidates = rows
          .where((m) => m.evidence > 0 && m.state != 'mastered')
          .toList()
        ..sort((a, b) => a.score.compareTo(b.score));
      if (mounted) {
        setState(() => _weakest = candidates.isEmpty ? null : candidates.first);
      }
    } catch (_) {}
  }

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final sp = context.watch<SchoolProvider>();
    if (!sp.isEnrolled) return const SizedBox.shrink();

    final gradeId = sp.curriculum?['grade_id']?.toString();
    final grade = gradeId?.replaceFirst('grade-', '');
    final w = _weakest;
    final title = grade == null
        ? dayTr(context, 'today.examPrep', 'Exam prep')
        : '${dayTr(context, 'today.examPrep', 'Exam prep')} · $grade';

    return _Gap(
      child: DaySection(
        title: title,
        eyebrow: dayTrAr(context, 'today.calm.examEyebrow', 'Exam prep', 'الاستعداد للامتحان'),
        actionLabel: context.t('auto.my_mastery'),
        onAction: () => _push(const MasteryScreen()),
        child: DaySurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _push(const MockExamListScreen()),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const DayAppIcon(
                          icon: LucideIcons.clipboardList,
                          tint: DayTone.blue,
                          size: 44,
                          shadow: false,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.t('page.mockExams'),
                                style: DbType.body.copyWith(
                                  color: c.text,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                context.t(
                                    'auto.timed_exams_like_the_ministerial_format'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.caption
                                    .copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Icon(dayChevron(context), size: 18, color: c.textFaint),
                      ],
                    ),
                  ),
                ),
              ),
              if (w != null) ...[
                Divider(height: 1, color: c.border, indent: 72),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _push(const MasteryScreen()),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const DayIconTile(
                            icon: LucideIcons.target,
                            tint: DayTone.orange,
                            size: 44,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dayTr(context, 'today.focusNext',
                                      'Focus next'),
                                  style: DbType.caption.copyWith(
                                    color: DayTone.orange,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${w.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DbType.body.copyWith(
                                    color: c.text,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DayProgressBar(
                                  value: (w.score as num).toDouble(),
                                  track:
                                  DayTone.orange.withValues(alpha: 0.14),
                                  fill: DayTone.orange,
                                  height: 5,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${((w.score as num) * 100).round()}%',
                            style: DbType.body.copyWith(
                              color: c.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── League ───────────────────────────────────────────────────────────────

const _leagueColors = {
  'Bronze': Color(0xFFCD7F32),
  'Silver': Color(0xFF9AA8B0),
  'Gold': Color(0xFFE6B400),
  'Sapphire': Color(0xFF1CB0F6),
  'Ruby': Color(0xFFFF4B4B),
  'Emerald': Color(0xFF34C759),
  'Diamond': Color(0xFF7B61FF),
};

const _leagueEmojis = {
  'Bronze': '🥉',
  'Silver': '🥈',
  'Gold': '🥇',
  'Sapphire': '💎',
  'Ruby': '❤️‍🔥',
  'Emerald': '💚',
  'Diamond': '💠',
};

class _LeagueCard extends StatefulWidget {
  const _LeagueCard({required this.tick});
  final int tick;

  @override
  State<_LeagueCard> createState() => _LeagueCardState();
}

class _LeagueCardState extends State<_LeagueCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(false));
  }

  @override
  void didUpdateWidget(covariant _LeagueCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _fetch(true);
  }

  void _fetch(bool force) {
    if (!mounted) return;
    try {
      context.read<LeagueProvider>().load(force: force);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final d = context.watch<LeagueProvider>().data;
    if (d.standings.isEmpty) return const SizedBox.shrink();

    final tint = _leagueColors[d.league] ?? c.primary;
    final emoji = _leagueEmojis[d.league] ?? '🏆';
    final rank = d.myRank;
    final promo = rank > 0 && rank <= d.promotionCutoff;
    final demo = rank > d.demotionCutoff;

    final above = d.standings.where((s) => s.rank == rank - 1).toList();
    final gap = above.isEmpty ? 0 : above.first.weeklyXp - d.weeklyXp + 1;

    final (statusText, statusTint) = promo
        ? (dayTr(context, 'today.promotionZone', 'Promotion zone'),
    DayTone.green)
        : demo
        ? (dayTr(context, 'today.demotionZone', 'Danger zone'),
    DayTone.red)
        : (dayTr(context, 'today.safeZone', 'Keep going'), c.textMuted);

    return _Gap(
      child: DaySection(
        title: context.t('nav.league'),
        child: DayPressable(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LeagueScreen()),
          ),
          child: DaySurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: tint.withValues(alpha: 0.5), width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.league,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.title.copyWith(
                              color: c.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${d.weeklyXp} XP · ${context.t('leaderboard.thisWeek')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.caption.copyWith(color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '#$rank',
                          style: DbType.titleLg.copyWith(
                            color: tint,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          statusText,
                          style: DbType.caption.copyWith(
                            color: statusTint,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (gap > 0 && above.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.trendingUp, size: 15, color: tint),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _tx(context, 'today.xpToPass',
                                '{n} XP to pass {name}', {
                                  'n': '$gap',
                                  'name': above.first.username,
                                }),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.caption.copyWith(
                              color: c.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Friends' activity ────────────────────────────────────────────────────

class _FriendsActivity extends StatelessWidget {
  const _FriendsActivity({required this.items});
  final List items;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final shown = items.take(3).toList();
    return DaySection(
      title: dayTrAr(context, 'home.recentActivity', 'Growing together', 'ننمو معًا'),
      eyebrow: dayTrAr(context, 'today.calm.community', 'Around you', 'من حولك'),
      actionLabel: context.t('home.viewAll'),
      onAction: () => Navigator.pushNamed(context, DayDest.feed.route),
      child: DaySurface(
        child: shown.isEmpty
            ? DayEmpty(
          icon: LucideIcons.sparkles,
          tint: DayTone.purple,
          title: context.t('auto.no_activity_yet'),
          subtitle:
          context.t('auto.complete_a_lesson_to_appear_in_the_feed'),
        )
            : Column(
          children: [
            for (var i = 0; i < shown.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.border, indent: 68),
              _FeedRow(
                item: Map<String, dynamic>.from(shown[i] as Map),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final icon = (item['icon'] ?? '✨').toString();
    final username = (item['username'] ?? '').toString();
    final title = (item['title'] ?? '').toString();
    final subtitle = item['subtitle']?.toString();
    final createdAt = DateTime.tryParse(item['createdAt']?.toString() ?? '');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(fontSize: 19)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: DbType.body.copyWith(color: c.text),
                    children: [
                      TextSpan(
                        text: username,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(text: ' '),
                      TextSpan(text: title),
                    ],
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ],
            ),
          ),
          if (createdAt != null) ...[
            const SizedBox(width: 8),
            Text(
              dayTimeAgo(context, createdAt),
              style: DbType.caption.copyWith(color: c.textFaint),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Loading + error ──────────────────────────────────────────────────────

/// Shimmer placeholder shaped exactly like the Today tab.
class _TodayLoading extends StatelessWidget {
  const _TodayLoading({super.key});

  @override
  Widget build(BuildContext context) => const TodaySkeleton();
}

class _TodayError extends StatelessWidget {
  const _TodayError({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DbEmptyState(
      icon: LucideIcons.cloudOff,
      title: context.t('auto.couldnt_load_your_day'),
      body: context.t('auto.check_your_connection_and_try_again'),
      actionLabel: context.t('common.retry'),
      onAction: onRetry,
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────

/// Translation with {placeholders} and an English fallback.
String _tx(BuildContext context, String key, String fallback,
    Map<String, String> params) {
  final v = context.t(key, params);
  if (v != key) return v;
  var out = fallback;
  params.forEach((k, val) => out = out.replaceAll('{$k}', val));
  return out;
}
