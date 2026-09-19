import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../theme/app_theme.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SocialProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<SocialProvider>(
          builder: (context, social, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return RefreshIndicator(
                  onRefresh: () => social.loadAll(),
                  color: AppColors.green,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 40 : 20,
                      vertical: wide ? 32 : 20,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 700),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _backButton(() => Navigator.pop(context)),
                                const SizedBox(width: 8),
                                Text('FEED', style: AppText.dateLine(p.slate)),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text('Activity',
                                style: AppText.sectionTitle(p.ink)),
                            const SizedBox(height: 6),
                            Text(
                              'Recent progress from you and your friends.',
                              style: AppText.body(p.slate),
                            ),
                            const SizedBox(height: 24),
                            if (social.loading && social.feed.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 40),
                                child: Center(
                                  child: CircularProgressIndicator(
                                      color: AppColors.green),
                                ),
                              )
                            else if (social.feed.isEmpty)
                              _empty()
                            else
                              ...social.feed.map(_activityCard),
                          ],
                        ),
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

  Widget _empty() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.neutral200.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.neutral200, width: 2),
      ),
      child: Column(
        children: [
          const Text('📭', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 12),
          const Text(
            'Nothing here yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.neutral700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Complete a lesson to appear in the feed.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.neutral500),
          ),
        ],
      ),
    );
  }

  Widget _activityCard(SocialActivity a) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.neutral200, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                a.icon ?? _defaultIcon(a.activityType),
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.neutral700,
                      height: 1.35,
                    ),
                    children: [
                      TextSpan(
                        text: a.username,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const TextSpan(text: '  '),
                      TextSpan(text: a.title),
                    ],
                  ),
                ),
                if (a.subtitle != null && a.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    a.subtitle!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.neutral500,
                    ),
                  ),
                ],
                if (a.createdAt != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _timeAgo(a.createdAt!),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.neutral400,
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

  String _defaultIcon(String type) {
    switch (type) {
      case 'lesson_complete':
        return '🎓';
      case 'streak_milestone':
        return '🔥';
      case 'level_up':
        return '⬆️';
      case 'achievement_unlock':
        return '🎖️';
      case 'legendary_complete':
        return '🏆';
      case 'league_promotion':
        return '📈';
      default:
        return '✨';
    }
  }

  String _timeAgo(String iso) {
    try {
      final t = DateTime.parse(iso).toLocal();
      final diff = DateTime.now().difference(t);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${t.day}/${t.month}/${t.year}';
    } catch (_) {
      return '';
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
}
