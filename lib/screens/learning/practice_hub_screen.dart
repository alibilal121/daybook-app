import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/practice_provider.dart';
import '../../theme/app_theme.dart';

class PracticeHubScreen extends StatefulWidget {
  const PracticeHubScreen({super.key});

  @override
  State<PracticeHubScreen> createState() => _PracticeHubScreenState();
}

class _PracticeHubScreenState extends State<PracticeHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PracticeProvider>().loadSummary();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<PracticeProvider>(
          builder: (context, pp, _) {
            final s = pp.summary;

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
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Back row
                          Row(
                            children: [
                              _backButton(() => Navigator.pop(context)),
                              const SizedBox(width: 8),
                              Text('PRACTICE',
                                  style: AppText.dateLine(p.slate)),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Text(daybookDateLine(),
                              style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text('Practice Hub',
                              style: AppText.sectionTitle(p.ink)),
                          const SizedBox(height: 6),
                          Text(
                            'Sharpen your skills with focused drills.',
                            style: AppText.body(p.slate),
                          ),

                          const SizedBox(height: 28),

                          // Practice cards
                          _PracticeCard(
                            icon: '🎯',
                            title: 'Mistakes',
                            subtitle:
                                '${s.mistakesToReview} exercise${s.mistakesToReview == 1 ? "" : "s"} to review',
                            color: AppColors.rose,
                            enabled: s.mistakesToReview > 0,
                            onTap: () => Navigator.pushNamed(
                                context, '/practice/mistakes'),
                          ),
                          const SizedBox(height: 12),
                          _PracticeCard(
                            icon: '⚡',
                            title: 'Match Madness',
                            subtitle: 'Timed word-matching challenge',
                            color: AppColors.amber,
                            enabled: true,
                            onTap: () =>
                                Navigator.pushNamed(context, '/match-madness'),
                          ),
                          const SizedBox(height: 12),
                          _PracticeCard(
                            icon: '⚡',
                            title: 'Side Quests',
                            subtitle: 'Timed challenges for bonus XP',
                            color: AppColors.rose,
                            enabled: true,
                            onTap: () =>
                                Navigator.pushNamed(context, '/side-quests'),
                          ),
                          const SizedBox(height: 12),
                          _PracticeCard(
                            icon: '📻',
                            title: 'DuoRadio',
                            subtitle: 'Short audio stories to train your ear',
                            color: AppColors.violet,
                            enabled: true,
                            onTap: () => Navigator.pushNamed(context, '/radio'),
                          ),
                          const SizedBox(height: 12),
                          _PracticeCard(
                            icon: '📖',
                            title: 'Listening',
                            subtitle: 'Practice understanding spoken Chinese',
                            color: AppColors.sky,
                            enabled: true,
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Listening practice coming soon'),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          _PracticeCard(
                            icon: '🗣️',
                            title: 'Speaking',
                            subtitle: 'Practice pronunciation',
                            color: AppColors.violet,
                            enabled: true,
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Speaking practice coming soon'),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          _PracticeCard(
                            icon: '🏆',
                            title: 'Legendary',
                            subtitle:
                                '${s.legendaryCompleted} lessons mastered',
                            color: AppColors.amber,
                            enabled: true,
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Tap a lesson in the path to try Legendary mode'),
                                ),
                              );
                            },
                          ),

                          const SizedBox(height: 32),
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
}

class _PracticeCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _PracticeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.5,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border(
              top: BorderSide(color: color, width: 2),
              left: BorderSide(color: color, width: 2),
              right: BorderSide(color: color, width: 2),
              bottom: BorderSide(color: color, width: 4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(icon, style: const TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.neutral700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.neutral500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color, size: 28),
            ],
          ),
        ),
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
          border: Border(
            top: BorderSide(color: AppColors.neutral200, width: 2),
            left: BorderSide(color: AppColors.neutral200, width: 2),
            right: BorderSide(color: AppColors.neutral200, width: 2),
            bottom: BorderSide(color: AppColors.neutral200, width: 4),
          ),
        ),
        child: const Icon(Icons.arrow_back_rounded,
            color: AppColors.neutral700, size: 22),
      ),
    ),
  );
}
