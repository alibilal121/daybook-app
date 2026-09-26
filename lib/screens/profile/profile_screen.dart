import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/db/db.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/profile/avatar_uploader.dart';
import '../../widgets/profile/cover_uploader.dart';
import '../../core/i18n/l10n.dart';
import '../../models/profile.dart';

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
      context.read<ProfileProvider>().loadAll();
    });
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
    // Don't push a bare '/login' route — that removes the root AuthGate
    // from the tree entirely, so a later successful login has nothing left
    // listening to AuthProvider and never navigates anywhere. Pop to the
    // root instead — it's already showing LoginScreen reactively since
    // logout() fired notifyListeners() above.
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
            onAction: () => context.read<ProfileProvider>().loadAll(force: true),
          );
        } else {
          final s = pp.stats;
          child = SingleChildScrollView(
            key: const ValueKey('loaded'),
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x6, DbSpace.x6, DbSpace.x6, DbSpace.x12,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 672),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _userCard(context, user, s),
                    const SizedBox(height: DbSpace.x5),
                    _statsStrip(context, s),
                    if (pp.calendar.isNotEmpty) ...[
                      const SizedBox(height: DbSpace.x5),
                      _streakCard(context, pp.calendar),
                    ],
                    if (pp.activity.isNotEmpty) ...[
                      const SizedBox(height: DbSpace.x5),
                      _activityCard(context, pp.activity),
                    ],
                    if (pp.wins.isNotEmpty) ...[
                      const SizedBox(height: DbSpace.x5),
                      _winsCard(context, pp.wins),
                    ],
                    const SizedBox(height: DbSpace.x5),
                    _extraStats(context, s),
                    const SizedBox(height: DbSpace.x5),
                    _detailStats(context, s),
                    const SizedBox(height: DbSpace.x5),
                    _quickLinks(context, s),
                    const SizedBox(height: DbSpace.x5),
                    _signOutCard(context),
                    const SizedBox(height: DbSpace.x5),
                    _footer(context),
                  ],
                ),
              ),
            ),
          );
        }
        return AnimatedSwitcher(
          duration: DbMotion.base,
          switchInCurve: DbMotion.easeOut,
          switchOutCurve: DbMotion.easeIn,
          child: child,
        );
      },
    );
  }

  // Banner height and avatar size are tuned together: the avatar's
  // bottom half sits on the card body, its top half overlaps the
  // banner, center resting on the banner's bottom edge — the standard
  // Twitter/LinkedIn profile-header treatment.
  static const double _bannerHeight = 140;
  static const double _avatarSize = 88;

  Widget _userCard(BuildContext context, dynamic user, dynamic s) {
    final c = DbColors.of(context);
    final username = (s.username as String).isNotEmpty
        ? s.username as String
        : (user?.username as String? ?? 'User');
    final email = (user?.email as String?) ?? '';
    final coverUrl = user?.cover as String?;

    return DbCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DbRadius.xl),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: _bannerHeight),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DbSpace.x6, DbSpace.x3, DbSpace.x6, DbSpace.x6,
                  ),
                  child: _identityBlock(context, username, email, s),
                ),
              ],
            ),
            // Banner layer.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _bannerHeight,
              child: _banner(context, coverUrl),
            ),
            PositionedDirectional(
              top: DbSpace.x3,
              end: DbSpace.x3,
              child: CoverUploader(
                currentUrl: coverUrl,
                onUploaded: (_) {},
              ),
            ),
            // Avatar overlaps the banner's bottom edge, ringed in the
            // card's own background so it "cuts into" the banner.
            Positioned(
              top: _bannerHeight - _avatarSize / 2,
              left: DbSpace.x6,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.surface,
                ),
                child: AvatarUploader(
                  currentUrl: user?.avatar as String?,
                  username: username,
                  size: _avatarSize,
                  showChangeLabel: false,
                  onUploaded: (_) {},
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _banner(BuildContext context, String? coverUrl) {
    final c = DbColors.of(context);
    final fallback = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [c.primary, c.accent],
      ),
    );
    if (coverUrl == null || coverUrl.isEmpty) {
      return DecoratedBox(decoration: fallback);
    }
    return Image.network(
      coverUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: _bannerHeight,
      errorBuilder: (_, __, ___) => DecoratedBox(decoration: fallback),
    );
  }

  Widget _identityBlock(
      BuildContext context, String username, String email, dynamic s) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 420;
        final identity = _identity(context, username, email, s);
        final xp = _totalXp(context, s, alignEnd: wide);
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: identity),
              const SizedBox(width: DbSpace.x3),
              xp,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            identity,
            const SizedBox(height: DbSpace.x4),
            xp,
          ],
        );
      },
    );
  }

  Widget _identity(BuildContext context, String username, String email, dynamic s) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DbType.heading.copyWith(color: c.text),
        ),
        if (email.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.body.copyWith(color: c.textMuted),
          ),
        ],
        const SizedBox(height: DbSpace.x3),
        Wrap(
          spacing: DbSpace.x2,
          runSpacing: DbSpace.x1 + 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (s.league != null)
              DbPill(
                label: '${s.league!.name} ${context.t('nav.league')}',
                icon: LucideIcons.trophy,
                color: c.accent,
              ),
            if (s.joinedAt != null)
              Text(
                '${context.t('profile.joined')} ${_fmtDate(s.joinedAt as DateTime)}',
                style: DbType.caption.copyWith(
                  color: c.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _totalXp(BuildContext context, dynamic s, {bool alignEnd = true}) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.t('profile.totalXp').toUpperCase(),
          style: DbType.label.copyWith(color: c.textFaint),
        ),
        const SizedBox(height: DbSpace.x1),
        Text(
          _thousands(s.totalXp as int?),
          style: DbType.display.copyWith(color: c.text),
        ),
      ],
    );
  }

  Widget _statsStrip(BuildContext context, dynamic s) {
    final c = DbColors.of(context);
    final streak = (s.streak as int?) ?? 0;
    final cards = [
      _StatData(
        icon: LucideIcons.flame,
        iconColor: c.accent,
        label: context.t('profile.streak').toUpperCase(),
        value: streak == 1
            ? context.t('common.day', {'n': '$streak'})
            : context.t('common.days', {'n': '$streak'}),
      ),
      _StatData(
        icon: LucideIcons.star,
        iconColor: c.warning,
        label: context.t('profile.totalXp').toUpperCase(),
        value: _thousands(s.totalXp as int?),
      ),
      _StatData(
        icon: LucideIcons.gem,
        iconColor: c.info,
        label: context.t('profile.gems').toUpperCase(),
        value: _thousands(s.gems as int?),
      ),
      _StatData(
        icon: LucideIcons.heart,
        iconColor: c.danger,
        label: context.t('profile.hearts').toUpperCase(),
        value: '${s.hearts as int? ?? 0} / 5',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 640;
        return GridView.count(
          crossAxisCount: wide ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: DbSpace.x3,
          crossAxisSpacing: DbSpace.x3,
          childAspectRatio: 1.9,
          children: cards.map((d) => _statCard(context, d)).toList(),
        );
      },
    );
  }

  Widget _statCard(BuildContext context, _StatData d) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x4, vertical: DbSpace.x3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(d.icon, size: 16, color: d.iconColor),
              const SizedBox(width: DbSpace.x2),
              Expanded(
                child: Text(
                  d.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.label.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x2),
          Text(
            d.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.display.copyWith(color: c.text, fontSize: 20),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    final c = DbColors.of(context);
    return DbCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x5, DbSpace.x4, DbSpace.x5, DbSpace.x4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(title, style: DbType.title.copyWith(color: c.text)),
                ),
                Icon(icon, size: 16, color: c.textMuted),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
          Padding(
            padding: const EdgeInsets.all(DbSpace.x5),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _streakCard(BuildContext context, List<StreakDay> days) {
    final c = DbColors.of(context);
    final activeCount = days.where((d) => d.active).length;
    final totalXp = days.fold<int>(0, (a, d) => a + d.xp);
    return _sectionCard(
      context,
      title: context.t('profile.streak'),
      icon: LucideIcons.flame,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _miniStat(context, c, LucideIcons.calendar,
                    '$activeCount / ${days.length}', context.t('profile.activeDays')),
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: _miniStat(context, c, LucideIcons.zap,
                    _thousands(totalXp), context.t('profile.totalXp')),
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x4),
          _Heatmap(days: days, color: c.primary, border: c.border),
        ],
      ),
    );
  }

  Widget _activityCard(BuildContext context, List<ActivityItem> items) {
    final c = DbColors.of(context);
    final recent = items.take(8).toList();
    return _sectionCard(
      context,
      title: context.t('profile.activityFeed'),
      icon: LucideIcons.activity,
      child: Column(
        children: [
          for (var i = 0; i < recent.length; i++) ...[
            _activityRow(context, c, recent[i]),
            if (i < recent.length - 1)
              Divider(height: 1, color: c.border, indent: 32),
          ],
        ],
      ),
    );
  }

  Widget _activityRow(BuildContext context, DbColors c, ActivityItem a) {
    final icon = _activityIcon(a.type);
    final label = _activityLabel(context, a);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: c.primarySubtle,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 14, color: c.primary),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DbType.body.copyWith(color: c.text),
            ),
          ),
          if (a.createdAt != null) ...[
            const SizedBox(width: DbSpace.x2),
            Text(
              _timeAgo(a.createdAt!),
              style: DbType.caption.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  IconData _activityIcon(String type) {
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

  String _activityLabel(BuildContext context, ActivityItem a) {
    if (a.lessonTitle != null && a.lessonTitle!.isNotEmpty) {
      return '${context.t('auto.completed_nice_work')} · ${a.lessonTitle}';
    }
    return a.type.replaceAll('_', ' ');
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return context.t('auto.just_now');
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 30) return '${diff.inDays}d';
    return '${(diff.inDays / 30).floor()}mo';
  }

  Widget _winsCard(BuildContext context, List<Map<String, dynamic>> wins) {
    final c = DbColors.of(context);
    final recent = wins.take(5).toList();
    return _sectionCard(
      context,
      title: context.t('work.recentWins'),
      icon: LucideIcons.trophy,
      child: Column(
        children: [
          for (var i = 0; i < recent.length; i++) ...[
            _winRow(context, c, recent[i]),
            if (i < recent.length - 1)
              Divider(height: 1, color: c.border, indent: 32),
          ],
        ],
      ),
    );
  }

  Widget _winRow(BuildContext context, DbColors c, Map<String, dynamic> win) {
    final text = (win['text'] ?? win['body'] ?? '').toString();
    final createdAt = win['created_at']?.toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: c.primarySubtle,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(LucideIcons.check, size: 14, color: c.primary),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.body.copyWith(color: c.text)),
                if (createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    _timeAgo(DateTime.tryParse(createdAt) ?? DateTime.now()),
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

  Widget _extraStats(BuildContext context, ProfileStats s) {
    final c = DbColors.of(context);
    return _sectionCard(
      context,
      title: context.t('profile.stats'),
      icon: LucideIcons.barChart2,
      child: Row(
        children: [
          Expanded(
            child: _miniStat(context, c, LucideIcons.radio,
                '${s.radioCompleted}', 'Radio'),
          ),
          const SizedBox(width: DbSpace.x2),
          Expanded(
            child: _miniStat(context, c, LucideIcons.trophy,
                '${s.legendaryCompleted}', 'Legendary'),
          ),
          const SizedBox(width: DbSpace.x2),
          Expanded(
            child: _miniStat(context, c, LucideIcons.snowflake,
                '${s.streakFreezes}', 'Freezes'),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, DbColors c, IconData icon,
      String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: c.primary),
            const SizedBox(width: 4),
            Expanded(
              child: Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.title.copyWith(color: c.text)),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.caption.copyWith(color: c.textMuted)),
      ],
    );
  }

  Widget _detailStats(BuildContext context, dynamic s) {
    final c = DbColors.of(context);
    final items = [
      _DetailData(LucideIcons.graduationCap, '${s.lessonsCompleted}', context.t('profile.lessons').toUpperCase()),
      _DetailData(LucideIcons.bookOpen, '${s.unitsCompleted}', context.t('profile.units').toUpperCase()),
      _DetailData(LucideIcons.messageCircle, '${s.wordsLearned}', context.t('profile.wordsLearned').toUpperCase()),
      _DetailData(LucideIcons.award, '${s.achievementsUnlocked}', context.t('profile.achievements').toUpperCase()),
      _DetailData(LucideIcons.flame, '${s.longestStreak}', context.t('profile.longestStreak').toUpperCase()),
      _DetailData(LucideIcons.calendar, '${s.activeDays}', context.t('profile.activeDays').toUpperCase()),
    ];

    return DbCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x5, DbSpace.x4, DbSpace.x5, DbSpace.x4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.t('profile.stats'),
                    style: DbType.title.copyWith(color: c.text),
                  ),
                ),
                Icon(LucideIcons.trendingUp, size: 16, color: c.textMuted),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 640;
              final cols = wide ? 3 : 2;
              final rows = wide ? 2 : 3;
              return Column(
                children: [
                  for (int r = 0; r < rows; r++)
                    Row(
                      children: [
                        for (int col = 0; col < cols; col++)
                          Expanded(
                            child: _detailTile(
                              context,
                              items[r * cols + col],
                              showRight: col < cols - 1,
                              showBottom: r < rows - 1,
                            ),
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _detailTile(
    BuildContext context,
    _DetailData d, {
    required bool showRight,
    required bool showBottom,
  }) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.all(DbSpace.x5),
      decoration: BoxDecoration(
        border: Border(
          right: showRight ? BorderSide(color: c.border) : BorderSide.none,
          bottom: showBottom ? BorderSide(color: c.border) : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.primarySubtle,
              borderRadius: DbRadius.rMd,
            ),
            alignment: Alignment.center,
            child: Icon(d.icon, size: 18, color: c.primary),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  d.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.titleLg.copyWith(color: c.text),
                ),
                const SizedBox(height: DbSpace.x1),
                Text(
                  d.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.label.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickLinks(BuildContext context, dynamic s) {
    final c = DbColors.of(context);
    final rows = [
      _QuickRow(LucideIcons.settings, context.t('common.settings'), context.t('auto.preferences'), '/settings'),
      _QuickRow(LucideIcons.bookmark, context.t('profile.vocabulary'), context.t('dashboard.savedWords'), '/learn/vocabulary'),
      _QuickRow(LucideIcons.bookOpen, context.t('learn.stories'), context.t('auto.read_listen'), '/learn/stories'),
      _QuickRow(LucideIcons.award, context.t('profile.achievements'),
          '${s.achievementsUnlocked} badges unlocked', '/learn/achievements'),
      _QuickRow(LucideIcons.trophy, context.t('profile.leaderboard'), context.t('auto.see_your_rank'),
          '/gamification/leaderboard'),
      _QuickRow(LucideIcons.gem, context.t('auto.shop'), context.t('auto.spend_your_gems'),
          '/gamification/shop'),
      _QuickRow(LucideIcons.mic, context.t('profile.myRecordings'), context.t('auto.speaking_practice'),
          '/practice/speaking'),
      _QuickRow(LucideIcons.users, context.t('auto.friends'), context.t('auto.find_and_compare'), '/social'),
      _QuickRow(LucideIcons.trendingUp, context.t('profile.activityFeed'), context.t('dashboard.friendUpdates'), '/social/feed'),
      _QuickRow(LucideIcons.shieldCheck, 'Two-factor auth', 'Extra security',
          '/profile/security'),
      _QuickRow(LucideIcons.smartphone, context.t('profile.phoneNumber'), context.t('auto.verify_phone'), '/profile/phone'),
    ];

    return DbCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x5, DbSpace.x4, DbSpace.x5, DbSpace.x4,
            ),
            child: Text(
              context.t('nav.explore'),
              style: DbType.title.copyWith(color: c.text),
            ),
          ),
          Divider(height: 1, color: c.border),
          for (var i = 0; i < rows.length; i++) ...[
            DbListRow(
              title: rows[i].label,
              subtitle: rows[i].sub,
              leadingIcon: rows[i].icon,
              trailing: Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
              onTap: () => Navigator.pushNamed(context, rows[i].route),
            ),
            if (i < rows.length - 1) Divider(height: 1, color: c.border, indent: DbSpace.x4, endIndent: DbSpace.x4),
          ],
        ],
      ),
    );
  }

  Widget _signOutCard(BuildContext context) {
    return DbCard(
      padding: EdgeInsets.zero,
      child: DbListRow(
        title: context.t('nav.signout'),
        subtitle: context.t('auto.you_will_be_returned_to_the_login_page'),
        leadingIcon: LucideIcons.logOut,
        onTap: _logout,
      ),
    );
  }

  Widget _footer(BuildContext context) {
    final c = DbColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: DbSpace.x2),
        child: Text(
          'Daybook - v1.0.0',
          style: DbType.caption.copyWith(color: c.textFaint),
        ),
      ),
    );
  }
}


class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days, required this.color, required this.border});
  final List<StreakDay> days;
  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const cols = 15;
        const spacing = 4.0;
        final cell = (constraints.maxWidth - (cols - 1) * spacing) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: days.map((d) {
            return Container(
              width: cell,
              height: cell,
              decoration: BoxDecoration(
                color: d.active ? color : color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: border, width: 0.5),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        DbSpace.x6, DbSpace.x6, DbSpace.x6, DbSpace.x12,
      ),
      physics: const NeverScrollableScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: Column(
            children: [
              const DbCourseCardSkeleton(),
              const SizedBox(height: DbSpace.x5),
              const DbStatGridSkeleton(count: 4, height: 76),
              const SizedBox(height: DbSpace.x5),
              const DbListSkeleton(rows: 3, showAvatar: false),
              const SizedBox(height: DbSpace.x5),
              const DbListSkeleton(rows: 5, showAvatar: false),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatData {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  _StatData({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
}

class _DetailData {
  final IconData icon;
  final String value;
  final String label;
  _DetailData(this.icon, this.value, this.label);
}

class _QuickRow {
  final IconData icon;
  final String label;
  final String sub;
  final String route;
  _QuickRow(this.icon, this.label, this.sub, this.route);
}

String _thousands(int? n) {
  final v = n ?? 0;
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return v < 0 ? '-$buf' : buf.toString();
}

String _fmtDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[d.month - 1]} ${d.year}';
}
