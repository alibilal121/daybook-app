import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/db/db.dart';
import '../../widgets/daybook_ui/daybook_ui.dart';
import '../../widgets/gamification/streak_repair_banner.dart';
import '../../widgets/gamification/streak_wager_card.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Today (Home tab) — "what should I do now?"
//
// Owns: greeting, continue lesson, current streak / gems / hearts,
//       daily goal, school continue, shortcuts to act (DayDest.today),
//       friends' activity.
// Does NOT show (lives elsewhere): lifetime XP & stats, streak history,
//       achievements, settings → Profile tab · recent chats → Chat tab.
// ═══════════════════════════════════════════════════════════════════════════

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

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (_loading) {
      child = const _TodaySkeleton(key: ValueKey('loading'));
    } else if (_error || _data == null) {
      child = _TodayError(key: const ValueKey('error'), onRetry: _load);
    } else {
      child = RefreshIndicator(
        key: const ValueKey('body'),
        onRefresh: _load,
        edgeOffset: 8,
        child: _TodayBody(
          data: _data!,
          schoolContinue: _schoolContinue,
          onNavigate: widget.onNavigate,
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
  });
  final Map<String, dynamic> data;
  final Map<String, dynamic>? schoolContinue;
  final ValueChanged<String> onNavigate;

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
    return DayPage(
      maxWidth: 760,
      gap: 18,
      sections: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Greeting(),
            StreakRepairBanner(),
            StreakWagerCard(),
          ],
        ),
        if (continueLesson != null) _ContinueHero(lesson: continueLesson!),
        _StatusRow(progress: progress),
        if (dayInt(goal['target']) > 0) _DailyGoalCard(goal: goal),
        if (_showSchool) _SchoolContinueCard(data: schoolContinue!),
        _Shortcuts(pendingRequests: pendingRequests, onNavigate: onNavigate),
        _FriendsActivity(items: feed),
      ],
    );
  }
}

// ── Greeting ─────────────────────────────────────────────────────────────

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? dayTr(context, 'today.goodMorning', 'Good morning')
        : hour < 18
            ? dayTr(context, 'today.goodAfternoon', 'Good afternoon')
            : dayTr(context, 'today.goodEvening', 'Good evening');
    final date =
        MaterialLocalizations.of(context).formatFullDate(DateTime.now());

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
            greeting,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.heading.copyWith(
              color: c.text,
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Continue hero ────────────────────────────────────────────────────────

class _ContinueHero extends StatelessWidget {
  const _ContinueHero({required this.lesson});
  final Map<String, dynamic> lesson;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final title = (lesson['title'] ??
            lesson['name'] ??
            context.t('auto.continue_learning'))
        .toString();
    final course = lesson['courseName']?.toString();
    final progress =
        ((lesson['progress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
    final lessonId = lesson['id']?.toString();
    const white = Colors.white;

    return DayPressable(
      onTap: lessonId == null
          ? null
          : () => Navigator.pushNamed(
                context,
                '/lessons',
                arguments: {'lessonId': lessonId, 'lessonTitle': title},
              ),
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
              child: DayBlob(size: 190, color: white.withValues(alpha: 0.12)),
            ),
            Positioned(
              left: -40,
              bottom: -80,
              child: DayBlob(size: 170, color: white.withValues(alpha: 0.07)),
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
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                dayTr(context, 'today.continue', 'Continue'),
                                style: DbType.caption.copyWith(
                                  color: white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              title,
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
                            if (course != null && course.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                course,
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
                        width: 52,
                        height: 52,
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
                          padding: const EdgeInsetsDirectional.only(start: 3),
                          child: Icon(Icons.play_arrow_rounded,
                              size: 30, color: c.primary),
                        ),
                      ),
                    ],
                  ),
                  if (progress > 0) ...[
                    const SizedBox(height: 18),
                    DayProgressBar(
                      value: progress,
                      track: white.withValues(alpha: 0.22),
                      fill: white,
                      height: 7,
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${(progress * 100).round()}% complete',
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
    );
  }
}

// ── Status: today's streak, gems to spend, hearts left ───────────────────

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.progress});
  final Map<String, dynamic> progress;

  @override
  Widget build(BuildContext context) {
    final streak = dayInt(progress['streak']);
    final gems = dayInt(progress['gems']);
    final hearts = dayInt(progress['hearts']);
    final heartsMax =
        progress['hearts_max'] == null ? 5 : dayInt(progress['hearts_max']);

    final tiles = [
      _StatusTile(
        icon: LucideIcons.flame,
        tint: DayTone.orange,
        value: '$streak',
        label: context.t('game.streak'),
      ),
      _StatusTile(
        icon: LucideIcons.gem,
        tint: DayTone.blue,
        value: dayCompact(gems),
        label: context.t('game.gems'),
      ),
      _StatusTile(
        icon: LucideIcons.heart,
        tint: DayTone.red,
        value: '$hearts/$heartsMax',
        label: context.t('game.hearts'),
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: tiles[i]),
        ],
      ],
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DaySurface(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          DayIconTile(icon: icon, tint: tint, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: DbType.titleLg.copyWith(
                      color: c.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.caption.copyWith(
                    color: c.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Daily goal ───────────────────────────────────────────────────────────

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({required this.goal});
  final Map<String, dynamic> goal;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final done = dayInt(goal['done']);
    final target = dayInt(goal['target']);
    final pct = (done / target).clamp(0.0, 1.0);
    final remaining = (target - done).clamp(0, target);
    final complete = done >= target;
    final segments = math.min(target, 10);

    return DaySurface(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          SizedBox(
            width: 86,
            height: 86,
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
                        size: 30, color: DayTone.green)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$done',
                            style: DbType.titleLg.copyWith(
                              color: c.text,
                              fontSize: 24,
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
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('home.todayGoal'),
                  style: DbType.title.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  complete
                      ? context.t('auto.completed_nice_work')
                      : '$remaining more lesson${remaining == 1 ? "" : "s"} to go',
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
      ),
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
    const stroke = 9.0;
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

// ── School continue ──────────────────────────────────────────────────────

class _SchoolContinueCard extends StatelessWidget {
  const _SchoolContinueCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lessonId = data['lesson_id']?.toString();
    final lessonTitle = (data['lesson_title'] ??
            data['lessonTitle'] ??
            context.t('auto.continue_lesson'))
        .toString();
    final unitTitle = data['unit_title']?.toString();
    final subjectName = data['subject_name']?.toString();
    final accent =
        dayParseHex(data['subject_color']?.toString()) ?? DayTone.blue;

    return DayPressable(
      onTap: lessonId == null
          ? null
          : () => Navigator.pushNamed(context, '/school/lessons/$lessonId'),
      child: DaySurface(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      DayIconTile(
                        icon: LucideIcons.graduationCap,
                        tint: accent,
                        size: 46,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              [
                                dayTr(context, 'today.continueSchool',
                                    'Continue school'),
                                if (subjectName != null &&
                                    subjectName.isNotEmpty)
                                  subjectName,
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.caption.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              lessonTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.title.copyWith(
                                color: c.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (unitTitle != null && unitTitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                unitTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    DbType.caption.copyWith(color: c.textMuted),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(dayChevron(context), size: 20, color: c.textFaint),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shortcuts (app grid) ─────────────────────────────────────────────────

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.pendingRequests, required this.onNavigate});
  final int pendingRequests;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final links = DayDest.today;

    return DaySection(
      title: context.t('auto.jump_to'),
      child: DaySurface(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 560 ? 8 : 4;
            return GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: links.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                mainAxisExtent: 92,
              ),
              itemBuilder: (context, i) {
                final d = links[i];
                return DayPressable(
                  onTap: () => onNavigate(d.route),
                  child: Column(
                    children: [
                      DayAppIcon(
                        icon: d.icon,
                        tint: d.tint,
                        badge: d == DayDest.friends ? pendingRequests : 0,
                      ),
                      const SizedBox(height: 7),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          d.label(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: DbType.caption.copyWith(
                            color: c.text,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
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
    final shown = items.take(5).toList();
    return DaySection(
      title: context.t('home.recentActivity'),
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

// ── Skeleton + error ─────────────────────────────────────────────────────

class _TodaySkeleton extends StatelessWidget {
  const _TodaySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, kBottomNavReserve),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        DbCourseCardSkeleton(),
        SizedBox(height: 18),
        DbStatGridSkeleton(count: 3, height: 64),
        SizedBox(height: 18),
        _DailyGoalCardSkeleton(),
        SizedBox(height: 18),
        DbListSkeleton(rows: 4, showAvatar: false),
      ],
    );
  }
}

class _DailyGoalCardSkeleton extends StatelessWidget {
  const _DailyGoalCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbShimmer(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: c.border),
        ),
        child: const Row(
          children: [
            DbSkeletonCircle(size: 86),
            SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DbSkeletonBox(width: 110, height: 15),
                  SizedBox(height: 8),
                  DbSkeletonBox(width: 150, height: 12),
                  SizedBox(height: 14),
                  DbSkeletonBox(width: 180, height: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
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
