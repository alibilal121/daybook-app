import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/profile/avatar_uploader.dart';

class _Tw {
  static const orange500  = Color(0xFFF97316);
  static const amber500   = Color(0xFFF59E0B);
  static const sky500     = Color(0xFF0EA5E9);
  static const rose500    = Color(0xFFF43F5E);
  static const emerald50  = Color(0xFFECFDF5);
  static const emerald200 = Color(0xFFA7F3D0);
  static const amber50    = Color(0xFFFFFBEB);
  static const amber700   = Color(0xFFB45309);
  static const cyan50     = Color(0xFFECFEFF);
}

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
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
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
    final p = AppPalette.of(context);
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: p.surface,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Consumer<ProfileProvider>(
        builder: (context, pp, _) {
          if (pp.loading && pp.stats.username.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          final s = pp.stats;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 672),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _userCard(context, p, user, s),
                    const SizedBox(height: 20),
                    _statsStrip(context, p, s),
                    const SizedBox(height: 20),
                    _detailStats(context, p, s),
                    const SizedBox(height: 20),
                    _quickLinks(context, p, s),
                    const SizedBox(height: 20),
                    _signOutCard(context, p),
                    const SizedBox(height: 20),
                    _footer(p),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _userCard(BuildContext context, AppPalette p, dynamic user, dynamic s) {
    final wide = MediaQuery.of(context).size.width >= 640;
    final username = (s.username as String).isNotEmpty
        ? s.username as String
        : (user?.username as String? ?? 'User');
    final email = (user?.email as String?) ?? '';

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.line),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_Tw.emerald50, Colors.white, _Tw.cyan50],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _DashedBorderPainter(
                    color: _Tw.emerald200,
                    radius: 12,
                    strokeWidth: 2,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _avatar(user, username, s),
                        const SizedBox(width: 20),
                        Expanded(child: _identity(p, username, email, s)),
                        const SizedBox(width: 12),
                        _totalXp(p, s),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _avatar(user, username, s),
                            const SizedBox(width: 16),
                            Expanded(child: _identity(p, username, email, s)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _totalXp(p, s, alignEnd: false),
                      ],
                    ),
            ),
            PositionedDirectional(
              top: 12,
              end: 12,
              child: _coverButton(p),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(dynamic user, String username, dynamic s) {
    return AvatarUploader(
      currentUrl: user?.avatar as String?,
      username: username,
      size: 80,
      onUploaded: (_) {},
    );
  }

  Widget _identity(AppPalette p, String username, String email, dynamic s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
            color: p.ink,
          ),
        ),
        if (email.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, color: p.slate),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (s.league != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _Tw.amber50,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.emoji_events, size: 12, color: _Tw.amber700),
                    const SizedBox(width: 4),
                    Text(
                      '${s.league!.name} League',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _Tw.amber700,
                      ),
                    ),
                  ],
                ),
              ),
            if (s.joinedAt != null)
              Text(
                'Joined ${_fmtDate(s.joinedAt as DateTime)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: p.slate,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _totalXp(AppPalette p, dynamic s, {bool alignEnd = true}) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'TOTAL XP',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 1.8,
            fontWeight: FontWeight.w500,
            color: p.slate,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _thousands(s.totalXp as int?),
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w600,
            letterSpacing: -1,
            color: p.ink,
          ),
        ),
      ],
    );
  }

  Widget _coverButton(AppPalette p) {
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(8),
      elevation: 1.5,
      shadowColor: Colors.black26,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _coverComingSoon,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: p.line),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.camera_alt_outlined, size: 14, color: p.ink),
              const SizedBox(width: 6),
              Text(
                'Upload cover',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statsStrip(BuildContext context, AppPalette p, dynamic s) {
    final streak = (s.streak as int?) ?? 0;
    final cards = [
      _StatData(
        icon: Icons.local_fire_department,
        iconColor: _Tw.orange500,
        label: 'STREAK',
        value: '$streak ${streak == 1 ? "day" : "days"}',
      ),
      _StatData(
        icon: Icons.star,
        iconColor: _Tw.amber500,
        label: 'TOTAL XP',
        value: _thousands(s.totalXp as int?),
      ),
      _StatData(
        icon: Icons.diamond,
        iconColor: _Tw.sky500,
        label: 'GEMS',
        value: _thousands(s.gems as int?),
      ),
      _StatData(
        icon: Icons.favorite,
        iconColor: _Tw.rose500,
        label: 'HEARTS',
        value: '${s.hearts as int? ?? 0} / 5',
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 640;
        return GridView.count(
          crossAxisCount: wide ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.2,
          children: cards.map((d) => _statCard(p, d)).toList(),
        );
      },
    );
  }

  Widget _statCard(AppPalette p, _StatData d) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(d.icon, size: 16, color: d.iconColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  d.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w500,
                    color: p.slate,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            d.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailStats(BuildContext context, AppPalette p, dynamic s) {
    final items = [
      _DetailData(Icons.school, '${s.lessonsCompleted}', 'LESSONS'),
      _DetailData(Icons.menu_book_outlined, '${s.unitsCompleted}', 'UNITS'),
      _DetailData(Icons.chat_bubble_outline, '${s.wordsLearned}', 'WORDS LEARNED'),
      _DetailData(Icons.workspace_premium_outlined, '${s.achievementsUnlocked}', 'ACHIEVEMENTS'),
      _DetailData(Icons.local_fire_department, '${s.longestStreak}', 'LONGEST STREAK'),
      _DetailData(Icons.calendar_today_outlined, '${s.activeDays}', 'ACTIVE DAYS'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Statistics',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: p.ink,
                    ),
                  ),
                ),
                Icon(Icons.trending_up, size: 16, color: p.slate),
              ],
            ),
          ),
          Container(height: 1, color: p.line),
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth >= 640;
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
                              p,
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
    AppPalette p,
    _DetailData d, {
    required bool showRight,
    required bool showBottom,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border(
          right: showRight ? BorderSide(color: p.line, width: 1) : BorderSide.none,
          bottom: showBottom ? BorderSide(color: p.line, width: 1) : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: p.pine.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(d.icon, size: 18, color: p.pine),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  d.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                    height: 1.0,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  d.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w500,
                    color: p.slate,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickLinks(BuildContext context, AppPalette p, dynamic s) {
    final rows = [
      _QuickRow(Icons.bookmark_border, 'Vocabulary', 'Saved words', '/learn/vocabulary'),
      _QuickRow(Icons.menu_book_outlined, 'Stories', 'Read & listen', '/learn/stories'),
      _QuickRow(Icons.workspace_premium_outlined, 'Achievements',
          '${s.achievementsUnlocked} badges unlocked', '/learn/achievements'),
      _QuickRow(Icons.emoji_events_outlined, 'Leaderboard', 'See your rank',
          '/gamification/leaderboard'),
      _QuickRow(Icons.diamond_outlined, 'Shop', 'Spend your gems',
          '/gamification/shop'),
      _QuickRow(Icons.mic_none, 'My recordings', 'Speaking practice',
          '/practice/speaking'),
      _QuickRow(Icons.people_outline, 'Friends', 'Find and compare', '/social'),
      _QuickRow(Icons.trending_up, 'Activity feed', 'Friend updates', '/social/feed'),
      _QuickRow(Icons.settings_outlined, 'Settings', 'Preferences', '/settings'),
      _QuickRow(Icons.verified_user_outlined, 'Two-factor auth', 'Extra security',
          '/profile/security'),
      _QuickRow(Icons.smartphone, 'Phone number', 'Verify phone', '/profile/phone'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Text(
              'Explore',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: p.ink,
              ),
            ),
          ),
          Container(height: 1, color: p.line),
          for (var i = 0; i < rows.length; i++) ...[
            _quickRowTile(context, p, rows[i]),
            if (i < rows.length - 1) Container(height: 1, color: p.line),
          ],
        ],
      ),
    );
  }

  Widget _quickRowTile(BuildContext context, AppPalette p, _QuickRow r) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, r.route),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.paper,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(r.icon, size: 18, color: p.slate),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      r.sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.slate),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                isRtl ? Icons.chevron_left : Icons.chevron_right,
                size: 16,
                color: p.slate.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _signOutCard(BuildContext context, AppPalette p) {
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _logout,
          hoverColor: AppColors.rose.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(Icons.logout, size: 18, color: p.slate),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sign out',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'You will be returned to the login page',
                        style: TextStyle(fontSize: 12, color: p.slate),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _footer(AppPalette p) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          'Daybook - v1.0.0',
          style: TextStyle(fontSize: 12, color: p.slate),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({
    required this.color,
    this.radius = 12,
    this.strokeWidth = 2,
    this.dashLength = 6,
    this.gapLength = 4,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()..addRRect(rrect);
    final dashed = _dashPath(path, dashLength, gapLength);
    canvas.drawPath(dashed, paint);
  }

  Path _dashPath(Path source, double dash, double gap) {
    final dest = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final len = (distance + dash) < metric.length
            ? dash
            : metric.length - distance;
        dest.addPath(metric.extractPath(distance, distance + len), Offset.zero);
        distance += dash + gap;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth ||
      old.dashLength != dashLength ||
      old.gapLength != gapLength;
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
