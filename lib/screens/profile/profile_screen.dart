import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/upload/upload_service.dart';
import '../../providers/profile_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/profile/avatar_uploader.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _coverUploading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileProvider>().loadAll(force: true);
    });
  }

  Future<void> _pickCover() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file == null) return;

    setState(() => _coverUploading = true);
    try {
      final api = context.read<ApiClient>();
      final upload = UploadService(api);
      final url = await upload.uploadFile(File(file.path), folder: 'covers');
      if (url != null) {
        await api.post('/users/cover', data: {'cover_url': url});
        if (!mounted) return;
        await context.read<AuthProvider>().refreshUser();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _coverUploading = false);
    }
  }

  Future<void> _removeCover() async {
    try {
      final api = context.read<ApiClient>();
      await api.delete('/users/cover');
      if (!mounted) return;
      await context.read<AuthProvider>().refreshUser();
    } catch (_) {}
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
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
              child: const Text('Sign out')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AuthProvider>().logout();
    } catch (_) {}
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
    }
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _userCard(context, p, user, s),
                  const SizedBox(height: 16),
                  _statsStrip(p, s),
                  const SizedBox(height: 16),
                  _detailStats(p, s),
                  const SizedBox(height: 16),
                  _quickLinks(context, p, s),
                  const SizedBox(height: 16),
                  _signOutRow(context, p),
                  const SizedBox(height: 8),
                  Center(
                    child: Text('Daybook · v1.0.0',
                        style: TextStyle(fontSize: 11, color: p.slate)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── User card with cover background ─────────────────────────────────
  Widget _userCard(BuildContext context, AppPalette p, user, dynamic s) {
    final coverUrl = user?.coverUrl as String?;
    final hasCover = coverUrl != null && coverUrl.isNotEmpty;
    final mediaBase = 'https://realtime.erydu.com/api';
    final coverPath =
        hasCover ? (coverUrl.startsWith('http') ? coverUrl : '$mediaBase$coverUrl') : null;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
        image: coverPath != null
            ? DecorationImage(
                image: NetworkImage(coverPath),
                fit: BoxFit.cover,
                colorFilter: const ColorFilter.mode(
                    Color(0xCCFFFFFF), BlendMode.srcOver),
              )
            : null,
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AvatarUploader(
                      currentUrl: user?.avatar as String?,
                      username: s.username,
                      size: 80,
                      onUploaded: (_) {},
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.username,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: p.ink,
                            ),
                          ),
                          if (user?.email != null) ...[
                            const SizedBox(height: 2),
                            Text(user!.email!,
                                style: TextStyle(fontSize: 13, color: p.slate)),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (s.league != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.amber
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '🏆 ${s.league!.name} League',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFB87B00),
                                    ),
                                  ),
                                ),
                              if (s.joinedAt != null)
                                Text(
                                  'Joined ${_fmtDate(s.joinedAt!)}',
                                  style: TextStyle(fontSize: 12, color: p.slate),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (MediaQuery.of(context).size.width >= 600)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('TOTAL XP',
                              style: TextStyle(
                                  fontSize: 10.5,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w700,
                                  color: p.slate)),
                          const SizedBox(height: 2),
                          Text(
                            _thousands(s.totalXp),
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                              color: p.ink,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          // Cover controls
          PositionedDirectional(
            top: 10,
            end: 10,
            child: Row(
              children: [
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _coverUploading ? null : _pickCover,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.line),
                      ),
                      child: Row(
                        children: [
                          const Text('📷', style: TextStyle(fontSize: 12)),
                          const SizedBox(width: 4),
                          Text(
                            _coverUploading
                                ? 'Uploading…'
                                : (hasCover ? 'Change cover' : 'Upload cover'),
                            style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: p.ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (hasCover) ...[
                  const SizedBox(width: 6),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _coverUploading ? null : _removeCover,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: p.line),
                        ),
                        alignment: Alignment.center,
                        child: const Text('🗑',
                            style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 4-card stats strip ────────────────────────────────────────────
  Widget _statsStrip(AppPalette p, dynamic s) {
    final cards = [
      _StatCardData(
          emoji: '🔥',
          label: 'STREAK',
          value: '${s.streak} ${s.streak == 1 ? "day" : "days"}',
          color: AppColors.orange),
      _StatCardData(
          emoji: '⭐',
          label: 'TOTAL XP',
          value: _thousands(s.totalXp),
          color: AppColors.amber),
      _StatCardData(
          emoji: '💎',
          label: 'GEMS',
          value: _thousands(s.gems),
          color: AppColors.sky),
      _StatCardData(
          emoji: '❤️',
          label: 'HEARTS',
          value: '${s.hearts} / ${s.heartsMax}',
          color: AppColors.rose),
    ];

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 600;
      return GridView.count(
        crossAxisCount: wide ? 4 : 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.0,
        children: cards
            .map((d) => _statCard(p, d))
            .toList(),
      );
    });
  }

  Widget _statCard(AppPalette p, _StatCardData d) {
    return Container(
      padding: const EdgeInsets.all(12),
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
              Text(d.emoji, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(d.label,
                  style: TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 1.0,
                      fontWeight: FontWeight.w700,
                      color: p.slate)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            d.value,
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: p.ink),
          ),
        ],
      ),
    );
  }

  // ── Detailed statistics (6 items) ────────────────────────────────
  Widget _detailStats(AppPalette p, dynamic s) {
    final items = [
      _DetailStat('🎓', '${s.lessonsCompleted}', 'Lessons'),
      _DetailStat('📖', '${s.unitsCompleted}', 'Units'),
      _DetailStat('💬', '${s.wordsLearned}', 'Words'),
      _DetailStat('🏆', '${s.achievementsUnlocked}', 'Achievements'),
      _DetailStat('🔥', '${s.longestStreak}', 'Longest streak'),
      _DetailStat('📅', '${s.activeDays}', 'Active days'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            child: Text('STATISTICS',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: p.ink)),
          ),
          Divider(height: 1, color: p.line),
          Padding(
            padding: const EdgeInsets.all(10),
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.3,
              children: items.map((it) => _detailTile(p, it)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailTile(AppPalette p, _DetailStat d) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(d.emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 6),
          Text(d.value,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: p.ink)),
          Text(d.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: p.slate)),
        ],
      ),
    );
  }

  // ── Quick links (11 rows) ────────────────────────────────────────
  Widget _quickLinks(BuildContext context, AppPalette p, dynamic s) {
    final rows = [
      _QuickRow('📖', 'Vocabulary', 'Saved words', '/learn/vocabulary'),
      _QuickRow('📚', 'Stories', 'Read & listen', '/learn/stories'),
      _QuickRow('🏆', 'Achievements',
          '${s.achievementsUnlocked} badges unlocked', '/learn/achievements'),
      _QuickRow('🥇', 'Leaderboard', 'See your rank', '/gamification/leaderboard'),
      _QuickRow('💎', 'Shop', 'Spend your gems', '/gamification/shop'),
      _QuickRow('🎤', 'My recordings', 'Speaking practice', '/practice/speaking'),
      _QuickRow('👥', 'Friends', 'Find and compare', '/social'),
      _QuickRow('📰', 'Activity feed', 'Friend updates', '/social/feed'),
      _QuickRow('⚙️', 'Settings', 'Preferences', '/settings'),
      _QuickRow('🛡️', 'Two-factor auth', 'Extra security', '/profile/security'),
      _QuickRow('📱', 'Phone number', 'Verify phone', '/profile/phone'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            child: Text('EXPLORE',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: p.ink)),
          ),
          Divider(height: 1, color: p.line),
          ...rows.map((r) => _quickRowTile(context, p, r)),
        ],
      ),
    );
  }

  Widget _quickRowTile(BuildContext context, AppPalette p, _QuickRow r) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, r.route),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.line)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.paper,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(r.emoji, style: const TextStyle(fontSize: 16)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.label,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p.ink)),
                    Text(r.sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.slate)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.slate),
            ],
          ),
        ),
      ),
    );
  }

  // ── Sign out ─────────────────────────────────────────────────────
  Widget _signOutRow(BuildContext context, AppPalette p) {
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _logout,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.logout, size: 20, color: p.slate),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sign out',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.rose)),
                      Text('Return to the login page',
                          style: TextStyle(fontSize: 12, color: p.slate)),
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
}

// ── Value types ────────────────────────────────────────────────────

class _StatCardData {
  final String emoji;
  final String label;
  final String value;
  final Color color;
  _StatCardData(
      {required this.emoji,
      required this.label,
      required this.value,
      required this.color});
}

class _DetailStat {
  final String emoji;
  final String value;
  final String label;
  _DetailStat(this.emoji, this.value, this.label);
}

class _QuickRow {
  final String emoji;
  final String label;
  final String sub;
  final String route;
  _QuickRow(this.emoji, this.label, this.sub, this.route);
}

// ── Helpers ────────────────────────────────────────────────────────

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
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${months[d.month - 1]} ${d.year}';
}
