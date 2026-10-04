import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/i18n/l10n.dart';
import '../../models/profile.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/db/db.dart';
import '../../widgets/daybook_ui/daybook_ui.dart';
import '../../widgets/daybook_ui/profile_parts.dart';
import '../../widgets/profile/avatar_uploader.dart';
import '../../widgets/profile/cover_uploader.dart';
import '../../widgets/daybook_ui/day_skeletons.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Profile (You tab) — "who am I and how far have I come?"
//
// Owns: identity (edge-to-edge cover, avatar, name, email, joined date,
//       league and total XP all in one summary), lifetime statistics,
//       streak history, wins, your own activity, achievements &
//       recordings, account settings, sign out.
// Does NOT show (lives elsewhere): today's streak / gems / hearts, daily
//       goal, practice shortcuts, friends' feed → Today tab.
//
// Visual pieces shared with UserProfileScreen live in profile_parts.dart.
// ═══════════════════════════════════════════════════════════════════════════

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pp = context.read<ProfileProvider>();
      pp.loadAll();
      // A fresh mount always starts scrolled to the top, but the flag on
      // ProfileProvider outlives this screen (it's app-wide state) -- reset
      // it so leaving scrolled-past and coming back doesn't start the
      // AppBar solid over a cover photo it hasn't actually scrolled past.
      pp.setScrolledPastCover(false);
    });
  }

  Future<void> _refresh() async {
    final dynamic r =
    (context.read<ProfileProvider>() as dynamic).loadAll(force: true);
    if (r is Future) await r;
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('auto.sign_out')),
        content: Text(context.t('auto.you_will_need_to_log_in_again')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.t('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
                backgroundColor: DbColors.of(ctx).danger),
            child: Text(context.t('nav.signout')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      context.read<AuthProvider>().logout();
    } catch (_) {}
    // Pop to the root (AuthGate) rather than pushing '/login' — pushing a
    // bare route removes the AuthGate listener and breaks the next login.
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Consumer<ProfileProvider>(
      builder: (context, pp, _) {
        Widget child;
        if (pp.loading && pp.stats.username.isEmpty) {
          child = const _ProfileSkeleton(key: ValueKey('loading'));
        } else if (pp.statsFailed && pp.stats.username.isEmpty) {
          child = DbEmptyState(
            key: const ValueKey('error'),
            icon: LucideIcons.wifiOff,
            title: context.t('auto.couldnt_load_your_profile'),
            body: context.t('auto.check_your_connection_and_try_again'),
            actionLabel: context.t('common.retry'),
            onAction: () =>
                context.read<ProfileProvider>().loadAll(force: true),
          );
        } else {
          final dynamic s = pp.stats;
          final statName = s.username is String ? s.username as String : '';
          final username =
          statName.isNotEmpty ? statName : (user?.username ?? 'User');
          final email = user?.email ?? '';
          final dynamic league = s.league;
          final joined = s.joinedAt is DateTime ? s.joinedAt as DateTime : null;

          child = RefreshIndicator(
            key: const ValueKey('loaded'),
            onRefresh: _refresh,
            edgeOffset: 8,
            child: DayPage(
              header: _CoverHeader(
                coverUrl: user?.cover,
                avatarUrl: user?.avatar,
                username: username,
              ),
              sections: [
                _IdentityCard(
                  username: username,
                  email: email,
                  xp: dayInt(s.totalXp),
                  league: league,
                  joined: joined,
                ),
                _LifetimeStats(stats: s),
                if (pp.calendar.isNotEmpty) _StreakHistory(days: pp.calendar),
                if (pp.wins.isNotEmpty) _Wins(wins: pp.wins),
                if (pp.activity.isNotEmpty) _YourActivity(items: pp.activity),
                _ProfileMenu(stats: s, onLogout: _logout),
              ],
            ),
          );
        }
        // Lets the shared dashboard AppBar know when to switch from
        // floating transparent (over the cover photo) to its normal solid
        // look -- bubbles up from DayPage's internal ListView without
        // needing a controller threaded through it.
        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            context
                .read<ProfileProvider>()
                .setScrolledPastCover(n.metrics.pixels > _kCoverHeight * 0.6);
            return false;
          },
          child: AnimatedSwitcher(
            duration: DbMotion.base,
            switchInCurve: DbMotion.easeOut,
            switchOutCurve: DbMotion.easeIn,
            child: child,
          ),
        );
      },
    );
  }
}

// ── Cover header (edge to edge) ─────────────────────────────────────────

const double _kCoverHeight = 220;
const double _kAvatarSize = 96;
const double _kAvatarRing = _kAvatarSize + PfAvatarRing.extra;

class _CoverHeader extends StatelessWidget {
  const _CoverHeader({
    required this.coverUrl,
    required this.avatarUrl,
    required this.username,
  });
  final String? coverUrl;
  final String? avatarUrl;
  final String username;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        PfCover(
          height: _kCoverHeight,
          url: AppConfig.resolveAssetUrl(coverUrl),
        ),
        // Anchored to the cover's own bottom edge -- clear of the
        // transparent AppBar's icon row regardless of status-bar height.
        PositionedDirectional(
          bottom: 12,
          end: 16,
          child: CoverUploader(currentUrl: coverUrl, onUploaded: (_) {}),
        ),
        Positioned(
          top: _kCoverHeight - _kAvatarRing / 2,
          left: 0,
          right: 0,
          child: Center(
            child: PfAvatarRing(
              child: AvatarUploader(
                currentUrl: avatarUrl,
                username: username,
                size: _kAvatarSize,
                showChangeLabel: false,
                onUploaded: (_) {},
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Identity: name, email, and the XP / joined / league summary ─────────

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.username,
    required this.email,
    required this.xp,
    required this.league,
    required this.joined,
  });
  final String username;
  final String email;
  final int xp;
  final dynamic league;
  final DateTime? joined;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final step = xp < 1000 ? 250 : (xp < 10000 ? 1000 : 5000);
    final prev = (xp ~/ step) * step;
    final next = prev + step;
    final progress = (xp - prev) / step;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Clears the avatar overlapping down from the cover header above.
        const SizedBox(height: _kAvatarRing / 2 + 10),
        Text(
          username,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DbType.heading.copyWith(
            color: c.text,
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        if (email.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            email,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.body.copyWith(color: c.textMuted),
          ),
        ],
        const SizedBox(height: 18),
        PfSummary(
          cells: [
            PfSummaryCell(
              icon: LucideIcons.zap,
              tint: DayTone.amber,
              value: dayThousands(xp),
              label: context.t('profile.totalXp'),
            ),
            if (joined != null)
              PfSummaryCell(
                icon: LucideIcons.calendarDays,
                tint: DayTone.blue,
                value: _fmtDate(joined!),
                label: context.t('profile.joined'),
              ),
            if (league != null)
              PfSummaryCell(
                icon: LucideIcons.trophy,
                tint: DayTone.indigo,
                value: '${league.name}',
                label: context.t('nav.league'),
              ),
          ],
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    dayTr(context, 'profile.nextMilestone', 'Next milestone'),
                    style: DbType.caption.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${dayThousands(xp)} / ${dayThousands(next)} XP',
                    style: DbType.caption.copyWith(
                      color: c.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DayProgressBar(
                value: progress,
                track: c.primary.withValues(alpha: 0.12),
                fill: c.primary,
                height: 8,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Lifetime statistics (grouped: learning · habits · milestones) ────────

class _LifetimeStats extends StatelessWidget {
  const _LifetimeStats({required this.stats});
  final dynamic stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    String n(dynamic v) => dayThousands(dayInt(v));

    return DaySection(
      title: context.t('profile.stats'),
      child: PfStatGrid(
        items: [
          // Learning
          PfStat(LucideIcons.graduationCap, DayTone.blue,
              n(s.lessonsCompleted), context.t('profile.lessons')),
          PfStat(LucideIcons.bookOpen, DayTone.teal, n(s.unitsCompleted),
              context.t('profile.units')),
          PfStat(LucideIcons.languages, DayTone.purple, n(s.wordsLearned),
              context.t('profile.wordsLearned')),
          // Habits
          PfStat(LucideIcons.calendar, DayTone.green, n(s.activeDays),
              context.t('profile.activeDays')),
          PfStat(LucideIcons.flame, DayTone.orange, n(s.longestStreak),
              context.t('profile.longestStreak')),
          PfStat(LucideIcons.snowflake, DayTone.sky, n(s.streakFreezes),
              dayTr(context, 'profile.freezes', 'Freezes')),
          // Milestones
          PfStat(LucideIcons.award, DayTone.amber, n(s.achievementsUnlocked),
              context.t('profile.achievements')),
          PfStat(LucideIcons.crown, DayTone.indigo, n(s.legendaryCompleted),
              dayTr(context, 'profile.legendary', 'Legendary')),
          PfStat(LucideIcons.radio, DayTone.pink, n(s.radioCompleted),
              dayTr(context, 'profile.radio', 'Radio')),
        ],
      ),
    );
  }
}

// ── Streak history ───────────────────────────────────────────────────────

class _StreakHistory extends StatelessWidget {
  const _StreakHistory({required this.days});
  final List<StreakDay> days;

  @override
  Widget build(BuildContext context) {
    final active = days.where((d) => d.active).length;
    final totalXp = days.fold<int>(0, (a, d) => a + d.xp);
    final maxXp = days.fold<int>(1, (a, d) => d.xp > a ? d.xp : a);

    return DaySection(
      title: dayTr(context, 'profile.streakHistory', 'Streak history'),
      child: DaySurface(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: PfMiniStat(
                    icon: LucideIcons.calendarCheck,
                    tint: DayTone.green,
                    value: '$active / ${days.length}',
                    label: context.t('profile.activeDays'),
                  ),
                ),
                Expanded(
                  child: PfMiniStat(
                    icon: LucideIcons.zap,
                    tint: DayTone.amber,
                    value: dayThousands(totalXp),
                    label: context.t('profile.totalXp'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            PfHeatmap(
              levels: [
                for (final d in days)
                  d.active ? 0.15 + 0.85 * (d.xp / maxXp).clamp(0.0, 1.0) : 0.0,
              ],
              lessLabel: dayTr(context, 'profile.less', 'Less'),
              moreLabel: dayTr(context, 'profile.more', 'More'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Wins ─────────────────────────────────────────────────────────────────

class _Wins extends StatelessWidget {
  const _Wins({required this.wins});
  final List<Map<String, dynamic>> wins;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final recent = wins.take(5).toList();

    return DaySection(
      title: context.t('work.recentWins'),
      child: DaySurface(
        child: Column(
          children: [
            for (var i = 0; i < recent.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.border, indent: 60),
              _winRow(context, c, recent[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _winRow(BuildContext context, DbColors c, Map<String, dynamic> w) {
    final text = (w['text'] ?? w['body'] ?? '').toString();
    final at = DateTime.tryParse(w['created_at']?.toString() ?? '');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DayIconTile(
            icon: LucideIcons.check,
            tint: DayTone.green,
            size: 32,
            circle: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (at != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    dayTimeAgo(context, at),
                    style: DbType.caption.copyWith(color: c.textFaint),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Your activity (timeline) ─────────────────────────────────────────────

class _YourActivity extends StatelessWidget {
  const _YourActivity({required this.items});
  final List<ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final recent = items.take(8).toList();

    return DaySection(
      title: dayTr(context, 'profile.yourActivity', 'Your activity'),
      child: DaySurface(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          children: [
            for (var i = 0; i < recent.length; i++)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 32,
                      child: Column(
                        children: [
                          DayIconTile(
                            icon: _icon(recent[i].type),
                            tint: _tint(recent[i].type),
                            size: 32,
                            circle: true,
                          ),
                          Expanded(
                            child: i < recent.length - 1
                                ? Container(
                              width: 2,
                              margin:
                              const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: c.border,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            )
                                : const SizedBox(height: 8),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                _label(context, recent[i]),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.body.copyWith(color: c.text),
                              ),
                            ),
                            if (recent[i].createdAt != null) ...[
                              const SizedBox(width: 8),
                              Text(
                                dayTimeAgo(context, recent[i].createdAt!),
                                style:
                                DbType.caption.copyWith(color: c.textFaint),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static IconData _icon(String type) {
    switch (type) {
      case 'lesson_complete':
      case 'lesson_completed':
        return LucideIcons.graduationCap;
      case 'unit_complete':
      case 'unit_completed':
        return LucideIcons.bookOpen;
      case 'achievement':
        return LucideIcons.award;
      case 'streak_milestone':
        return LucideIcons.flame;
      default:
        return LucideIcons.sparkles;
    }
  }

  static Color _tint(String type) {
    switch (type) {
      case 'lesson_complete':
      case 'lesson_completed':
        return DayTone.blue;
      case 'unit_complete':
      case 'unit_completed':
        return DayTone.teal;
      case 'achievement':
        return DayTone.amber;
      case 'streak_milestone':
        return DayTone.orange;
      default:
        return DayTone.purple;
    }
  }

  static String _label(BuildContext context, ActivityItem a) {
    if (a.lessonTitle != null && a.lessonTitle!.isNotEmpty) {
      return '${context.t('auto.completed_nice_work')} · ${a.lessonTitle}';
    }
    final t = a.type.replaceAll('_', ' ').trim();
    if (t.isEmpty) return dayTr(context, 'profile.activityGeneric', 'Activity');
    return t[0].toUpperCase() + t.substring(1);
  }
}

// ── Menu ─────────────────────────────────────────────────────────────────

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu({required this.stats, required this.onLogout});
  final dynamic stats;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final ach = dayInt(stats.achievementsUnlocked);

    DayMenuRow row(DayDest d, {String? sub}) => DayMenuRow(
      icon: d.icon,
      tint: d.tint,
      title: d.label(context),
      subtitle: sub ?? d.sub(context),
      onTap: () => Navigator.pushNamed(context, d.route),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DaySection(
          title: dayTr(context, 'nav.progress', 'Progress'),
          child: DayMenuGroup(rows: [
            for (final d in DayDest.profileProgress)
              d == DayDest.achievements
                  ? row(d, sub: '$ach ${d.sub(context)}')
                  : row(d),
          ]),
        ),
        const SizedBox(height: 20),
        DaySection(
          title: dayTr(context, 'profile.account', 'Account'),
          child: DayMenuGroup(rows: [
            for (final d in DayDest.profileAccount) row(d),
          ]),
        ),
        const SizedBox(height: 20),
        DayMenuGroup(rows: [
          DayMenuRow(
            icon: LucideIcons.logOut,
            tint: c.danger,
            title: context.t('nav.signout'),
            subtitle: context.t('auto.you_will_be_returned_to_the_login_page'),
            titleColor: c.danger,
            showChevron: false,
            onTap: onLogout,
          ),
        ]),
      ],
    );
  }
}

// ── Skeleton ─────────────────────────────────────────────────────────────

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const ProfileSkeleton();
}

String _fmtDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[d.month - 1]} ${d.year}';
}
