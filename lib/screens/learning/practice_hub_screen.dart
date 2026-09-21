import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/practice_provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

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
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: const Text('Practice Hub')),
      body: Consumer<PracticeProvider>(
        builder: (context, pp, _) {
          final s = pp.summary;

          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                  vertical: wide ? DbSpace.x8 : DbSpace.x5,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sharpen your skills with focused drills.',
                          style: DbType.body.copyWith(color: c.textMuted),
                        ),
                        const SizedBox(height: DbSpace.x6),

                        _PracticeCard(
                          icon: LucideIcons.target,
                          title: 'Mistakes',
                          subtitle:
                              '${s.mistakesToReview} exercise${s.mistakesToReview == 1 ? "" : "s"} to review',
                          color: c.danger,
                          enabled: s.mistakesToReview > 0,
                          onTap: () => Navigator.pushNamed(context, '/practice/mistakes'),
                        ),
                        const SizedBox(height: DbSpace.x3),
                        _PracticeCard(
                          icon: LucideIcons.zap,
                          title: 'Match Madness',
                          subtitle: 'Timed word-matching challenge',
                          color: c.warning,
                          enabled: true,
                          onTap: () => Navigator.pushNamed(context, '/match-madness'),
                        ),
                        const SizedBox(height: DbSpace.x3),
                        _PracticeCard(
                          icon: LucideIcons.zap,
                          title: 'Side Quests',
                          subtitle: 'Timed challenges for bonus XP',
                          color: c.danger,
                          enabled: true,
                          onTap: () => Navigator.pushNamed(context, '/side-quests'),
                        ),
                        const SizedBox(height: DbSpace.x3),
                        _PracticeCard(
                          icon: LucideIcons.radio,
                          title: 'Radio',
                          subtitle: 'Short audio stories to train your ear',
                          color: c.primary,
                          enabled: true,
                          onTap: () => Navigator.pushNamed(context, '/radio'),
                        ),
                        const SizedBox(height: DbSpace.x3),
                        _PracticeCard(
                          icon: LucideIcons.headphones,
                          title: 'Listening',
                          subtitle: 'Practice understanding spoken Chinese',
                          color: c.info,
                          enabled: true,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Listening practice coming soon')),
                            );
                          },
                        ),
                        const SizedBox(height: DbSpace.x3),
                        _PracticeCard(
                          icon: LucideIcons.mic,
                          title: 'Speaking',
                          subtitle: 'Practice pronunciation',
                          color: c.primary,
                          enabled: true,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Speaking practice coming soon')),
                            );
                          },
                        ),
                        const SizedBox(height: DbSpace.x3),
                        _PracticeCard(
                          icon: LucideIcons.trophy,
                          title: 'Legendary',
                          subtitle: '${s.legendaryCompleted} lessons mastered',
                          color: c.warning,
                          enabled: true,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Tap a lesson in the path to try Legendary mode')),
                            );
                          },
                        ),

                        const SizedBox(height: DbSpace.x8),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _PracticeCard extends StatelessWidget {
  final IconData icon;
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
    final c = DbColors.of(context);
    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: DbCard(
        onTap: enabled ? onTap : null,
        borderColor: color,
        padding: const EdgeInsets.all(DbSpace.x4 + 2),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: DbRadius.rLg,
              ),
              child: Center(child: Icon(icon, size: 28, color: color)),
            ),
            const SizedBox(width: DbSpace.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: DbType.titleLg.copyWith(color: c.text)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: DbType.caption.copyWith(color: c.textMuted)),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, color: color, size: 28),
          ],
        ),
      ),
    );
  }
}
