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
import '../../widgets/profile/avatar_uploader.dart';
import '../../widgets/profile/cover_uploader.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Profile (You tab) — "who am I and how far have I come?"
//
// Owns: identity (edge-to-edge cover, avatar, name, email, joined date,
//       league and total XP all in one summary), lifetime statistics,
//       streak history, wins, your own activity, achievements &
//       recordings, account settings, sign out.
// Does NOT show (lives elsewhere): today's streak / gems / hearts, daily
//       goal, practice shortcuts, friends' feed → Today tab.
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
const double _kAvatarRing = _kAvatarSize + 8;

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
    final c = DbColors.of(context);
    final bg = Theme.of(context).scaffoldBackgroundColor;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          height: _kCoverHeight,
          width: double.infinity,
          child: _Cover(url: coverUrl),
        ),
        // Anchored to the cover's own bottom edge instead of a fixed
        // distance from the top -- guaranteed clear of the transparent
        // AppBar's icon row regardless of status-bar height, rather than
        // guessing one "safe enough" top offset that still wasn't.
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
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: bg,
                border: Border.all(color: c.border, width: 1),
              ),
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

class _Cover extends StatelessWidget {
  const _Cover({required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final resolvedUrl = AppConfig.resolveAssetUrl(url);
    final hasPhoto = resolvedUrl != null && resolvedUrl.isNotEmpty;
    final fallback = ColoredBox(color: c.primary.withValues(alpha: 0.08));

    final image = hasPhoto
        ? Image.network(
            resolvedUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
          )
        : fallback;

    // The darkening gradient only earns its place over an actual photo —
    // it keeps the cover-uploader button legible. The flat fallback tint
    // is already low-contrast and doesn't need it.
    if (!hasPhoto) return image;
    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33000000), Color(0x00000000)],
              stops: [0, 0.55],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Identity: name, email, and the joined/XP/league summary ─────────────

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
        const SizedBox(height: _kAvatarRing / 2 + 12),
        Text(
          username,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DbType.heading.copyWith(
            color: c.text,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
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
        DaySurface(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _StatCell(
                  value: dayThousands(xp),
                  label: context.t('profile.totalXp'),
                ),
                if (joined != null) ...[
                  VerticalDivider(
                      width: 1, indent: 4, endIndent: 4, color: c.border),
                  _StatCell(
                    value: _fmtDate(joined!),
                    label: context.t('profile.joined'),
                  ),
                ],
                if (league != null) ...[
                  VerticalDivider(
                      width: 1, indent: 4, endIndent: 4, color: c.border),
                  _StatCell(
                    value: '${league.name}',
                    label: context.t('nav.league'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        DayProgressBar(
          value: progress,
          track: c.primary.withValues(alpha: 0.12),
          fill: c.primary,
          height: 6,
        ),
        const SizedBox(height: 6),
        Text(
          '${dayThousands(xp)} / ${dayThousands(next)} XP',
          textAlign: TextAlign.center,
          style: DbType.caption.copyWith(
            color: c.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.titleLg.copyWith(
              color: c.text,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.caption.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

// ── Lifetime statistics ──────────────────────────────────────────────────

class _LifetimeStats extends StatelessWidget {
  const _LifetimeStats({required this.stats});
  final dynamic stats;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final s = stats;
    final items = <(IconData, Color, int, String)>[
      (
        LucideIcons.graduationCap,
        DayTone.blue,
        dayInt(s.lessonsCompleted),
        context.t('profile.lessons')
      ),
      (
        LucideIcons.bookOpen,
        DayTone.teal,
        dayInt(s.unitsCompleted),
        context.t('profile.units')
      ),
      (
        LucideIcons.languages,
        DayTone.purple,
        dayInt(s.wordsLearned),
        context.t('profile.wordsLearned')
      ),
      (
        LucideIcons.award,
        DayTone.amber,
        dayInt(s.achievementsUnlocked),
        context.t('profile.achievements')
      ),
      (
        LucideIcons.flame,
        DayTone.orange,
        dayInt(s.longestStreak),
        context.t('profile.longestStreak')
      ),
      (
        LucideIcons.calendar,
        DayTone.green,
        dayInt(s.activeDays),
        context.t('profile.activeDays')
      ),
      (
        LucideIcons.radio,
        DayTone.pink,
        dayInt(s.radioCompleted),
        dayTr(context, 'profile.radio', 'Radio')
      ),
      (
        LucideIcons.crown,
        DayTone.indigo,
        dayInt(s.legendaryCompleted),
        dayTr(context, 'profile.legendary', 'Legendary')
      ),
      (
        LucideIcons.snowflake,
        DayTone.sky,
        dayInt(s.streakFreezes),
        dayTr(context, 'profile.freezes', 'Freezes')
      ),
    ];

    return DaySection(
      title: context.t('profile.stats'),
      child: DaySurface(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 480 ? 3 : 2;
            final rows = (items.length / cols).ceil();
            return Column(
              children: [
                for (var r = 0; r < rows; r++)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var col = 0; col < cols; col++)
                          Expanded(
                            child: r * cols + col < items.length
                                ? Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      border: BorderDirectional(
                                        end: col < cols - 1
                                            ? BorderSide(color: c.border)
                                            : BorderSide.none,
                                        bottom: r < rows - 1
                                            ? BorderSide(color: c.border)
                                            : BorderSide.none,
                                      ),
                                    ),
                                    child: _tile(c, items[r * cols + col]),
                                  )
                                : const SizedBox(),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tile(DbColors c, (IconData, Color, int, String) d) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayIconTile(icon: d.$1, tint: d.$2, size: 32),
        const SizedBox(height: 12),
        Text(
          dayThousands(d.$3),
          style: DbType.titleLg.copyWith(
            color: c.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          d.$4,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DbType.caption.copyWith(color: c.textMuted),
        ),
      ],
    );
  }
}

// ── Streak history ───────────────────────────────────────────────────────

class _StreakHistory extends StatelessWidget {
  const _StreakHistory({required this.days});
  final List<StreakDay> days;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final active = days.where((d) => d.active).length;
    final totalXp = days.fold<int>(0, (a, d) => a + d.xp);
    final maxXp = days.fold<int>(1, (a, d) => d.xp > a ? d.xp : a);

    return DaySection(
      title: dayTr(context, 'profile.streakHistory', 'Streak history'),
      child: DaySurface(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    icon: LucideIcons.calendarCheck,
                    tint: DayTone.green,
                    value: '$active / ${days.length}',
                    label: context.t('profile.activeDays'),
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    icon: LucideIcons.zap,
                    tint: DayTone.amber,
                    value: dayThousands(totalXp),
                    label: context.t('profile.totalXp'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                const cols = 15;
                const gap = 5.0;
                final cell = (constraints.maxWidth - (cols - 1) * gap) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final d in days)
                      Container(
                        width: cell,
                        height: cell,
                        decoration: BoxDecoration(
                          color: d.active
                              ? c.primary.withValues(
                                  alpha: 0.35 +
                                      0.65 * (d.xp / maxXp).clamp(0.0, 1.0))
                              : c.primary.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
    return Row(
      children: [
        DayIconTile(icon: icon, tint: tint, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.title.copyWith(
                  color: c.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
      ],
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
              if (i > 0) Divider(height: 1, color: c.border, indent: 58),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DayIconTile(
            icon: LucideIcons.check,
            tint: DayTone.green,
            size: 30,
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
                  style: DbType.body.copyWith(color: c.text),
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
    final t = a.type.replaceAll('_', ' ');
    return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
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
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, kBottomNavReserve),
      physics: const NeverScrollableScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: const Column(
            children: [
              DbCourseCardSkeleton(),
              SizedBox(height: 20),
              DbStatGridSkeleton(count: 4, height: 76),
              SizedBox(height: 20),
              DbListSkeleton(rows: 3, showAvatar: false),
              SizedBox(height: 20),
              DbListSkeleton(rows: 5, showAvatar: false),
            ],
          ),
        ),
      ),
    );
  }
}

String _fmtDate(DateTime d) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[d.month - 1]} ${d.year}';
}
