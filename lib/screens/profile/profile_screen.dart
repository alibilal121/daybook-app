import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/db/db.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/profile/avatar_uploader.dart';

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
      context.read<ProfileProvider>().loadAll(force: true);
    });
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to log in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
                backgroundColor: DbColors.of(ctx).danger),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      context.read<AuthProvider>().logout();
    } catch (_) {}
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
    }
  }

  void _coverComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cover upload is coming soon'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Consumer<ProfileProvider>(
      builder: (context, pp, _) {
        Widget child;
        if (pp.loading && pp.stats.username.isEmpty) {
          child = const _ProfileSkeleton(key: ValueKey('loading'));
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

  Widget _userCard(BuildContext context, dynamic user, dynamic s) {
    final wide = MediaQuery.of(context).size.width >= 640;
    final username = (s.username as String).isNotEmpty
        ? s.username as String
        : (user?.username as String? ?? 'User');
    final email = (user?.email as String?) ?? '';

    return DbCard(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(DbSpace.x6),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _avatar(user, username),
                      const SizedBox(width: DbSpace.x5),
                      Expanded(child: _identity(context, username, email, s)),
                      const SizedBox(width: DbSpace.x3),
                      _totalXp(context, s),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _avatar(user, username),
                          const SizedBox(width: DbSpace.x4),
                          Expanded(child: _identity(context, username, email, s)),
                        ],
                      ),
                      const SizedBox(height: DbSpace.x4),
                      _totalXp(context, s, alignEnd: false),
                    ],
                  ),
          ),
          PositionedDirectional(
            top: DbSpace.x3,
            end: DbSpace.x3,
            child: DbButton(
              label: 'Upload cover',
              icon: LucideIcons.camera,
              variant: DbButtonVariant.secondary,
              size: DbButtonSize.sm,
              onPressed: _coverComingSoon,
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(dynamic user, String username) {
    return AvatarUploader(
      currentUrl: user?.avatar as String?,
      username: username,
      size: 80,
      onUploaded: (_) {},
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
                label: '${s.league!.name} League',
                icon: LucideIcons.trophy,
                color: c.accent,
              ),
            if (s.joinedAt != null)
              Text(
                'Joined ${_fmtDate(s.joinedAt as DateTime)}',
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
          'TOTAL XP',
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
        label: 'STREAK',
        value: '$streak ${streak == 1 ? "day" : "days"}',
      ),
      _StatData(
        icon: LucideIcons.star,
        iconColor: c.warning,
        label: 'TOTAL XP',
        value: _thousands(s.totalXp as int?),
      ),
      _StatData(
        icon: LucideIcons.gem,
        iconColor: c.info,
        label: 'GEMS',
        value: _thousands(s.gems as int?),
      ),
      _StatData(
        icon: LucideIcons.heart,
        iconColor: c.danger,
        label: 'HEARTS',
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

  Widget _detailStats(BuildContext context, dynamic s) {
    final c = DbColors.of(context);
    final items = [
      _DetailData(LucideIcons.graduationCap, '${s.lessonsCompleted}', 'LESSONS'),
      _DetailData(LucideIcons.bookOpen, '${s.unitsCompleted}', 'UNITS'),
      _DetailData(LucideIcons.messageCircle, '${s.wordsLearned}', 'WORDS LEARNED'),
      _DetailData(LucideIcons.award, '${s.achievementsUnlocked}', 'ACHIEVEMENTS'),
      _DetailData(LucideIcons.flame, '${s.longestStreak}', 'LONGEST STREAK'),
      _DetailData(LucideIcons.calendar, '${s.activeDays}', 'ACTIVE DAYS'),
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
                    'Statistics',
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
      _QuickRow(LucideIcons.bookmark, 'Vocabulary', 'Saved words', '/learn/vocabulary'),
      _QuickRow(LucideIcons.bookOpen, 'Stories', 'Read & listen', '/learn/stories'),
      _QuickRow(LucideIcons.award, 'Achievements',
          '${s.achievementsUnlocked} badges unlocked', '/learn/achievements'),
      _QuickRow(LucideIcons.trophy, 'Leaderboard', 'See your rank',
          '/gamification/leaderboard'),
      _QuickRow(LucideIcons.gem, 'Shop', 'Spend your gems',
          '/gamification/shop'),
      _QuickRow(LucideIcons.mic, 'My recordings', 'Speaking practice',
          '/practice/speaking'),
      _QuickRow(LucideIcons.users, 'Friends', 'Find and compare', '/social'),
      _QuickRow(LucideIcons.trendingUp, 'Activity feed', 'Friend updates', '/social/feed'),
      _QuickRow(LucideIcons.settings, 'Settings', 'Preferences', '/settings'),
      _QuickRow(LucideIcons.shieldCheck, 'Two-factor auth', 'Extra security',
          '/profile/security'),
      _QuickRow(LucideIcons.smartphone, 'Phone number', 'Verify phone', '/profile/phone'),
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
              'Explore',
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
        title: 'Sign out',
        subtitle: 'You will be returned to the login page',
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
