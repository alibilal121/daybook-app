import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/audio/sound_service.dart';
import '../../providers/profile_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/profile/streak_calendar.dart';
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

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Consumer<ProfileProvider>(
          builder: (context, pp, _) {
            if (pp.loading && pp.stats.username.isEmpty) {
              return const LoadingView(message: 'Loading profile…');
            }

            final s = pp.stats;

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 40 : 24,
                    vertical: wide ? 32 : 24,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Back
                          Row(
                            children: [
                              _backButton(
                                  () => Navigator.of(context).maybePop()),
                              const SizedBox(width: 8),
                              Text('PROFILE', style: AppText.dateLine(p.slate)),
                              const Spacer(),
                              // Friends
                              GestureDetector(
                                onTap: () => Navigator.pushNamed(
                                    context, '/social/friends'),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.green.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Center(
                                    child: Text('👥',
                                        style: TextStyle(fontSize: 20)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const SizedBox(width: 8),
                              // Compare progress
                              GestureDetector(
                                onTap: () => Navigator.pushNamed(
                                    context, '/social/friends'),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.green.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Center(
                                    child: Text('⚖️',
                                        style: TextStyle(fontSize: 20)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Activity feed
                              GestureDetector(
                                onTap: () => Navigator.pushNamed(
                                    context, '/social/feed'),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.green.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Center(
                                    child: Text('📰',
                                        style: TextStyle(fontSize: 20)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Avatar + name
                          Center(
                            child: Column(
                              children: [
                                AvatarUploader(
                                  currentUrl: context
                                      .watch<AuthProvider>()
                                      .user
                                      ?.avatar,
                                  username: s.username,
                                  size: 96,
                                  onUploaded: (_) {},
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  s.username,
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    color: p.ink,
                                  ),
                                ),
                                if (s.league != null) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.amber
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '🏆 ${s.league!.name} League',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFFB87B00),
                                      ),
                                    ),
                                  ),
                                ],
                                if (s.joinedAt != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Joined ${_fmtDate(s.joinedAt!)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.slate,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          // Big stats row
                          Row(
                            children: [
                              Expanded(
                                child: _BigStat(
                                  icon: '🔥',
                                  value: '${s.streak}',
                                  label: 'day streak',
                                  color: AppColors.orange,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _BigStat(
                                  icon: '⭐',
                                  value: '${s.totalXp}',
                                  label: 'total XP',
                                  color: AppColors.amber,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _BigStat(
                                  icon: '💎',
                                  value: '${s.gems}',
                                  label: 'gems',
                                  color: AppColors.sky,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Streak calendar
                          if (pp.calendar.isNotEmpty) ...[
                            StreakCalendar(days: pp.calendar),
                            const SizedBox(height: 24),
                          ],

                          // Detailed stats grid
                          Text('STATISTICS', style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 12),
                          _StatsGrid(
                            items: [
                              _StatItem(
                                  '🎓', '${s.lessonsCompleted}', 'Lessons'),
                              _StatItem('📖', '${s.unitsCompleted}', 'Units'),
                              _StatItem('💬', '${s.wordsLearned}', 'Words'),
                              _StatItem(
                                  '🏆', '${s.achievementsUnlocked}', 'Badges'),
                              _StatItem('📻', '${s.radioCompleted}', 'Radio'),
                              _StatItem(
                                  '⭐', '${s.legendaryCompleted}', 'Legendary'),
                              _StatItem('📅', '${s.activeDays}', 'Days active'),
                              _StatItem(
                                  '🔥', '${s.longestStreak}', 'Longest streak'),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Recent activity
                          if (pp.activity.isNotEmpty) ...[
                            Text('RECENT ACTIVITY',
                                style: AppText.dateLine(p.slate)),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: AppColors.neutral200, width: 2),
                              ),
                              child: Column(
                                children: pp.activity.take(5).map((a) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Row(
                                      children: [
                                        Text(
                                          _iconFor(a.type),
                                          style: const TextStyle(fontSize: 18),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _labelFor(a.type),
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.neutral700,
                                                ),
                                              ),
                                              if (a.lessonTitle != null)
                                                Text(
                                                  a.lessonTitle!,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color: AppColors.neutral500,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (a.createdAt != null)
                                          Text(
                                            _fmtTime(a.createdAt!),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.neutral400,
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],

                          const SizedBox(height: 28),

                          // Actions
                          DuoButton(
                            label: 'Learn',
                            onPressed: () =>
                                Navigator.pushNamed(context, '/learn'),
                            variant: DuoButtonVariant.secondary,
                            size: DuoButtonSize.lg,
                            fullWidth: true,
                          ),
                          const SizedBox(height: 10),
                          DuoButton(
                            label: 'Daily wager',
                            onPressed: () {
                              sfx('tap');
                              Navigator.pushNamed(context, '/wager');
                            },
                            variant: DuoButtonVariant.secondary,
                            size: DuoButtonSize.lg,
                            fullWidth: true,
                          ),
                          const SizedBox(height: 10),
                          DuoButton(
                            label: 'Match leaderboard',
                            onPressed: () {
                              sfx('tap');
                              Navigator.pushNamed(
                                  context, '/match-leaderboard');
                            },
                            variant: DuoButtonVariant.secondary,
                            size: DuoButtonSize.lg,
                            fullWidth: true,
                          ),
                          const SizedBox(height: 10),
                          DuoButton(
                            label: 'Messages',
                            onPressed: () {
                              sfx('tap');
                              Navigator.pushNamed(context, '/chat');
                            },
                            variant: DuoButtonVariant.secondary,
                            size: DuoButtonSize.lg,
                            fullWidth: true,
                          ),
                          const SizedBox(height: 10),
                          DuoButton(
                            label: 'Blocked users',
                            onPressed: () {
                              sfx('tap');
                              Navigator.pushNamed(context, '/settings/blocked');
                            },
                            variant: DuoButtonVariant.secondary,
                            size: DuoButtonSize.lg,
                            fullWidth: true,
                          ),
                          const SizedBox(height: 10),
                          DuoButton(
                            label: 'Purchases',
                            onPressed: () {
                              sfx('tap');
                              Navigator.pushNamed(
                                  context, '/payments/purchases');
                            },
                            variant: DuoButtonVariant.secondary,
                            size: DuoButtonSize.lg,
                            fullWidth: true,
                          ),
                          const SizedBox(height: 10),
                          DuoButton(
                            label: 'Log out',
                            onPressed: () async {
                              sfx('tap');
                              context.read<AuthProvider>().logout();
                              if (context.mounted) {
                                Navigator.pushNamedAndRemoveUntil(
                                  context,
                                  '/login',
                                  (route) => false,
                                );
                              }
                            },
                            variant: DuoButtonVariant.dangerOutline,
                            size: DuoButtonSize.lg,
                            fullWidth: true,
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  String _iconFor(String type) {
    switch (type) {
      case 'lesson_complete':
        return '🎓';
      case 'xp_awarded':
        return '⭐';
      case 'exercise_correct':
        return '✅';
      case 'exercise_wrong':
        return '❌';
      case 'quest_complete':
        return '🎯';
      case 'streak_used':
        return '🔥';
      case 'gems_spent':
        return '💎';
      default:
        return '📌';
    }
  }

  String _labelFor(String type) {
    return type
        .split('_')
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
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
      'Dec'
    ];
    return '${months[d.month - 1]} ${d.year}';
  }

  String _fmtTime(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${(diff.inDays / 7).floor()}w';
  }
}

class _BigStat extends StatelessWidget {
  final String icon;
  final String value;
  final String label;
  final Color color;

  const _BigStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: AppColors.neutral500,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem {
  final String icon;
  final String value;
  final String label;
  _StatItem(this.icon, this.value, this.label);
}

class _StatsGrid extends StatelessWidget {
  final List<_StatItem> items;
  const _StatsGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.neutral200, width: 2),
      ),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 4,
        mainAxisSpacing: 12,
        crossAxisSpacing: 8,
        childAspectRatio: 0.85,
        children: items.map((it) {
          return Column(
            children: [
              Text(it.icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 6),
              Text(
                it.value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.neutral700,
                ),
              ),
              Text(
                it.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.neutral500,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

Widget _backButton(VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.neutral200, width: 2),
        ),
        child: const Icon(Icons.arrow_back_rounded,
            color: AppColors.neutral700, size: 22),
      ),
    ),
  );
}
