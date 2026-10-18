import '../../widgets/brand/erydu_icons.dart';
import '../../providers/auto_steps_provider.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'today_goal.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/i18n/l10n.dart';
import '../../features/adventure/services/adventure_api.dart';
import '../../features/adventure/world/broomrider/br_painter.dart';
import '../../features/adventure/world/broomrider/br_variants.dart';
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
import '../onboarding/daily_goal_screen.dart';
import '../../widgets/daybook_ui/day_skeletons.dart';

part 'today_up_next.part.dart';
part 'today_goals_and_quests.part.dart';
part 'today_review.part.dart';
part 'today_exam.part.dart';
part 'today_league.part.dart';
part 'today_activity.part.dart';

part 'today_extras.dart';
part 'today_extra_jumps.part.dart';
part 'today_extra_discovery.part.dart';
part 'today_extra_adventure.part.dart';
part 'today_extra_marketplace.part.dart';
part 'today_extra_reading.part.dart';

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
//   9. Keep exploring — Adventure character, bookshop discoveries + your library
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
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final generation = ++_loadGeneration;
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

        if (!mounted || generation != _loadGeneration) return;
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
          if (!mounted || generation != _loadGeneration) return;
        }
      }
    }

    if (!mounted || generation != _loadGeneration) return;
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
    return (kind == 'in_progress' || kind == 'next_unstarted') &&
        (schoolContinue?['lesson_id']?.toString().isNotEmpty ?? false);
  }

  @override
  Widget build(BuildContext context) {
    // Up next: a lesson already in progress wins; otherwise school first
    // (ministerial-exam prep is the core promise for school students).
    final lang = continueLesson == null
        ? null
        : _Next.language(context, continueLesson!);
    final school = _showSchool
        ? _Next.school(context, schoolContinue!, onReturn: onReload)
        : null;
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
        _TodayCard(goal: goal, tick: tick, onGoalChanged: onReload),
        _ReviewCard(tick: tick, onNavigate: onNavigate),
        _ExamCard(tick: tick),
        _YourDayCard(tick: tick, onNavigate: onNavigate),
        _LeagueCard(tick: tick),
        _Gap(
          child: TodayJumpToSection(
            pendingRequests: pendingRequests,
            onNavigate: onNavigate,
          ),
        ),
        _KeepExploring(tick: tick, onNavigate: onNavigate),
        _Gap(child: _FriendsActivity(items: feed)),
      ],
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
              EryduSymbol(icon: icon, size: 23, color: tint),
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

  factory _Next.school(BuildContext context, Map<String, dynamic> d,
      {Future<void> Function()? onReturn}) {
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
      progress: (dayInt(d['progress_pct']) / 100).clamp(0.0, 1.0),
      icon: LucideIcons.graduationCap,
      tint: dayParseHex(d['subject_color']?.toString()) ?? DayTone.blue,
      onTap: id == null
          ? null
          : (ctx) async {
              await Navigator.pushNamed(ctx, '/school/lessons/$id');
              if (ctx.mounted) await onReturn?.call();
            },
    );
  }
}
