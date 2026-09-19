import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/gamification/streak_repair_banner.dart';
import '../../widgets/gamification/streak_wager_card.dart';

/// Dashboard "Today" tab — mirrors the React TodayTab.jsx layout.
///
/// Pulls `GET /home-summary` and renders:
///   • stats strip (streak / XP / gems / hearts)
///   • daily goal bar
///   • continue-lesson CTA
///   • two-column: activity feed | recent chats
///   • quick links grid
class TodayTab extends StatefulWidget {
  const TodayTab({super.key});
  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  Map<String, dynamic>? _data;
  Map<String, dynamic>? _schoolContinue;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = false;
    });
    // Capture context-dependent things BEFORE any await
    final api = context.read<ApiClient>();
    final lang = context.read<LocaleProvider>().locale.languageCode;

    try {
      final r = await api.get('/home-summary');
      final raw = r.data;

      // Fetch school continue in parallel — mirrors React TodayTab.jsx
      Map<String, dynamic>? school;
      try {
        final sr = await api.get('/school/continue-lesson?lang=$lang');
        if (sr.data is Map) {
          school = Map<String, dynamic>.from(sr.data as Map);
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _data = raw is Map ? Map<String, dynamic>.from(raw) : null;
        _schoolContinue = school;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const _TodaySkeleton();
    if (_error || _data == null) return _TodayError(onRetry: _load);
    return RefreshIndicator(
      onRefresh: _load,
      child: _TodayBody(data: _data!, schoolContinue: _schoolContinue),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _TodayBody extends StatelessWidget {
  const _TodayBody({required this.data, this.schoolContinue});
  final Map<String, dynamic> data;
  final Map<String, dynamic>? schoolContinue;

  Map<String, dynamic> get progress =>
      Map<String, dynamic>.from(data['progress'] ?? const {});
  Map<String, dynamic> get goal =>
      Map<String, dynamic>.from(data['goal'] ?? const {});
  List get feed => (data['feed'] as List?) ?? const [];
  List get chats => (data['chats'] as List?) ?? const [];
  Map<String, dynamic>? get continueLesson {
    final c = data['continueLesson'];
    return c is Map ? Map<String, dynamic>.from(c) : null;
  }

  int get pendingRequests => (data['pendingRequests'] as num?)?.toInt() ?? 0;
  int get unreadTotal => (data['unreadTotal'] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const StreakRepairBanner(),
        const StreakWagerCard(),
        _StatsStrip(progress: progress),
        const SizedBox(height: 16),
        _DailyGoalCard(goal: goal),
        const SizedBox(height: 16),
        _ContinueLessonCard(lesson: continueLesson),
        if (schoolContinue != null) ...[
          const SizedBox(height: 16),
          _SchoolContinueCard(data: schoolContinue!),
        ],
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 720;
            final feedCard = _FeedCard(items: feed);
            final chatCard =
                _RecentChatsCard(chats: chats, unreadTotal: unreadTotal);
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: feedCard),
                  const SizedBox(width: 16),
                  Expanded(child: chatCard),
                ],
              );
            }
            return Column(
              children: [
                feedCard,
                const SizedBox(height: 16),
                chatCard,
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _QuickLinks(pendingRequests: pendingRequests),
      ],
    );
  }
}

// ── Stats strip ─────────────────────────────────────────────────────────────

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.progress});
  final Map<String, dynamic> progress;

  @override
  Widget build(BuildContext context) {
    final streak = (progress['streak'] as num?)?.toInt() ?? 0;
    final xp = (progress['totalXp'] as num?)?.toInt() ?? 0;
    final gems = (progress['gems'] as num?)?.toInt() ?? 0;
    final hearts = (progress['hearts'] as num?)?.toInt() ?? 0;
    final heartsMax = (progress['hearts_max'] as num?)?.toInt() ?? 5;

    final cards = [
      _StatCard(
        icon: Icons.local_fire_department,
        iconColor: Colors.orange,
        label: 'STREAK',
        value: '$streak ${streak == 1 ? "day" : "days"}',
      ),
      _StatCard(
        icon: Icons.star,
        iconColor: Colors.amber,
        label: 'TOTAL XP',
        value: _thousands(xp),
      ),
      _StatCard(
        icon: Icons.diamond,
        iconColor: Colors.lightBlue,
        label: 'GEMS',
        value: _thousands(gems),
      ),
      _StatCard(
        icon: Icons.favorite,
        iconColor: Colors.pink,
        label: 'HEARTS',
        value: '$hearts / $heartsMax',
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 720 ? 4 : 2;
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.2,
          children: cards,
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Daily goal ──────────────────────────────────────────────────────────────

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({required this.goal});
  final Map<String, dynamic> goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = (goal['lessonsToday'] as num?)?.toInt() ?? 0;
    final target = (goal['targetLessons'] as num?)?.toInt() ?? 0;
    final done = goal['completed'] == true;
    final pct = target > 0 ? ((today / target).clamp(0.0, 1.0)) : 0.0;
    final remaining = (target - today).clamp(0, target);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "TODAY'S GOAL",
                      style: TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w600,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$today / $target lessons',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              if (done)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '✅ Complete',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                )
              else
                Text(
                  '$remaining to go',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 6,
              backgroundColor: theme.dividerColor.withValues(alpha: 0.35),
              color: const Color(0xFF2B6E63),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Continue lesson ─────────────────────────────────────────────────────────

class _ContinueLessonCard extends StatelessWidget {
  const _ContinueLessonCard({required this.lesson});
  final Map<String, dynamic>? lesson;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF2B6E63);

    if (lesson == null) {
      return Material(
        color: accent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.pushNamed(context, '/learn'),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Text('🎓', style: TextStyle(fontSize: 24)),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GET STARTED',
                        style: TextStyle(
                          fontSize: 10.5,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Start your first lesson',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Pick a course and begin',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white70),
              ],
            ),
          ),
        ),
      );
    }

    final title = (lesson!['lesson_title'] ?? 'Lesson').toString();
    final course = (lesson!['course_name'] ?? '').toString();
    final unit = (lesson!['unit_title'] ?? '').toString();

    return Material(
      color: accent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.pushNamed(context, '/learn'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Text('🎓', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CONTINUE WHERE YOU LEFT OFF',
                      style: TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    if (course.isNotEmpty || unit.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        [course, unit].where((s) => s.isNotEmpty).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }
}


// ── School continue card (mirrors React TodayTab.jsx school block) ────────

class _SchoolContinueCard extends StatelessWidget {
  const _SchoolContinueCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final kind = (data['kind'] ?? '').toString();

    if (kind == 'not_enrolled') {
      return _schoolShell(
        context,
        bg: const Color(0xFF4F46E5),
        emoji: '🏫',
        kicker: 'SCHOOL',
        title: 'Pick your grade',
        subtitle: 'Start exam prep',
        onTap: () => Navigator.pushNamed(context, '/school'),
      );
    }

    if (kind == 'all_complete') {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFA7F3D0), width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF059669),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Text('🎉', style: TextStyle(fontSize: 24)),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SCHOOL COMPLETE',
                      style: TextStyle(
                          fontSize: 10.5, letterSpacing: 1.4,
                          fontWeight: FontWeight.w700, color: Color(0xFF047857))),
                  SizedBox(height: 4),
                  Text('All lessons done',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700,
                          color: Color(0xFF064E3B))),
                  SizedBox(height: 2),
                  Text('Great work!',
                      style: TextStyle(fontSize: 12, color: Color(0xFF047857))),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // in_progress or next_unstarted
    final subjectColor = _parseColor((data['subject_color'] ?? '').toString());
    final lessonTitle = (data['lesson_title'] ?? 'Continue lesson').toString();
    final subjectName = (data['subject_name'] ?? '').toString();
    final unitTitle = (data['unit_title'] ?? '').toString();
    final lessonId = (data['lesson_id'] ?? '').toString();
    final kicker = kind == 'in_progress' ? 'CONTINUE SCHOOL' : 'START SCHOOL';

    return _schoolShell(
      context,
      bg: subjectColor,
      emoji: '🏫',
      kicker: kicker,
      title: lessonTitle,
      subtitle: [subjectName, unitTitle].where((s) => s.isNotEmpty).join(' · '),
      onTap: lessonId.isEmpty
          ? null
          : () => Navigator.pushNamed(context, '/school/lessons/$lessonId'),
    );
  }

  Widget _schoolShell(
    BuildContext context, {
    required Color bg,
    required String emoji,
    required String kicker,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap ?? () => Navigator.pushNamed(context, '/school'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kicker,
                        style: const TextStyle(
                            fontSize: 10.5, letterSpacing: 1.4,
                            fontWeight: FontWeight.w600, color: Colors.white70)),
                    const SizedBox(height: 4),
                    Text(title,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(subtitle,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }

  static Color _parseColor(String hex) {
    if (hex.isEmpty) return const Color(0xFF2B6E63);
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length != 6) return const Color(0xFF2B6E63);
    final v = int.tryParse(clean, radix: 16);
    if (v == null) return const Color(0xFF2B6E63);
    return Color(0xFF000000 | v);
  }
}

// ── Activity feed ───────────────────────────────────────────────────────────

class _FeedCard extends StatelessWidget {
  const _FeedCard({required this.items});
  final List items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Card(
      title: 'Recent activity',
      icon: Icons.auto_awesome,
      actionLabel: 'View all',
      onAction: () => Navigator.pushNamed(context, '/social/feed'),
      child: items.isEmpty
          ? const _EmptyBlock(
              emoji: '📭',
              title: 'No activity yet',
              subtitle: 'Complete a lesson to appear in the feed',
            )
          : Column(
              children: [
                for (var i = 0; i < items.length && i < 5; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: theme.dividerColor.withValues(alpha: 0.4),
                    ),
                  _FeedRow(item: Map<String, dynamic>.from(items[i] as Map)),
                ],
              ],
            ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = (item['icon'] ?? '✨').toString();
    final username = (item['username'] ?? '').toString();
    final title = (item['title'] ?? '').toString();
    final subtitle = item['subtitle']?.toString();
    final createdAt = item['createdAt']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSurface,
                    ),
                    children: [
                      TextSpan(
                        text: username,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const TextSpan(text: ' '),
                      TextSpan(text: title),
                    ],
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
                if (createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    _timeAgo(createdAt),
                    style: TextStyle(
                      fontSize: 10,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.45),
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
}

// ── Recent chats ────────────────────────────────────────────────────────────

class _RecentChatsCard extends StatelessWidget {
  const _RecentChatsCard({required this.chats, required this.unreadTotal});
  final List chats;
  final int unreadTotal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Card(
      title: 'Recent chats',
      icon: Icons.chat_bubble_outline,
      badge: unreadTotal > 0 ? unreadTotal : null,
      actionLabel: 'View all',
      onAction: () => Navigator.pushNamed(context, '/chat'),
      child: chats.isEmpty
          ? _EmptyBlock(
              emoji: '💬',
              title: 'No conversations yet',
              subtitle: 'Find friends to chat with',
              onTap: () => Navigator.pushNamed(context, '/social/friends'),
            )
          : Column(
              children: [
                for (var i = 0; i < chats.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: theme.dividerColor.withValues(alpha: 0.4),
                    ),
                  _ChatRow(chat: Map<String, dynamic>.from(chats[i] as Map)),
                ],
              ],
            ),
    );
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({required this.chat});
  final Map<String, dynamic> chat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final id = chat['id'];
    final title = (chat['title'] ?? '?').toString();
    final preview = chat['lastMessagePreview']?.toString() ?? 'No messages';
    final unread = (chat['unreadCount'] as num?)?.toInt() ?? 0;
    final lastAt = chat['lastMessageAt']?.toString();
    final initial = title.isNotEmpty ? title[0].toUpperCase() : '?';

    return InkWell(
      onTap: () {
        if (id != null) {
          Navigator.pushNamed(
            context,
            '/chat/thread',
            arguments: {'chatId': id},
          );
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      if (lastAt != null)
                        Text(
                          _timeAgo(lastAt),
                          style: TextStyle(
                            fontSize: 10,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.45),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                      if (unread > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2B6E63),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Quick links ─────────────────────────────────────────────────────────────

class _QuickLinks extends StatelessWidget {
  const _QuickLinks({required this.pendingRequests});
  final int pendingRequests;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Mirrors React TodayTab.jsx QuickLink list (13 tiles, exact order)
    final links = [
      _QL('🎓', 'School Curriculum', 'Ministerial exam prep', '/school', null),
      _QL('🎓', 'Learn', 'Courses & lessons', '/learn', null),
      _QL('🎯', 'Practice', 'Sharpen your skills', '/practice', null),
      _QL('🎭', 'Roleplay', 'Practice conversations', '/practice/roleplay', null),
      _QL('🏆', 'Leaderboard', 'See your rank', '/gamification/leaderboard', null),
      _QL('⚡', 'Quests', 'Earn bonus XP', '/gamification/quests', null),
      _QL('🛍️', 'Shop', 'Spend your gems', '/gamification/shop', null),
      _QL('📖', 'Vocabulary', 'Saved words', '/learn/vocabulary', null),
      _QL('📚', 'Stories', 'Read & listen', '/learn/stories', null),
      _QL('🎖️', 'Achievements', 'Your badges', '/learn/achievements', null),
      _QL('👥', 'Friends', 'Compare progress', '/social',
          pendingRequests > 0 ? pendingRequests : null),
      _QL('📰', 'Activity', 'Friend updates', '/social/feed', null),
      _QL('👤', 'Profile', 'Stats & settings', '/profile', null),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'JUMP TO',
          style: TextStyle(
            fontSize: 10.5,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 900
                ? 4
                : c.maxWidth >= 600
                    ? 3
                    : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: links.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.6,
              ),
              itemBuilder: (context, i) => _QuickLinkTile(link: links[i]),
            );
          },
        ),
      ],
    );
  }
}

class _QL {
  const _QL(this.emoji, this.label, this.sub, this.route, this.badge);
  final String emoji;
  final String label;
  final String sub;
  final String route;
  final int? badge;
}

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({required this.link});
  final _QL link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.pushNamed(context, link.route),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(link.emoji, style: const TextStyle(fontSize: 17)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            link.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (link.badge != null && link.badge! > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2B6E63),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${link.badge}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      link.sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Reusable shells ─────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.icon,
    required this.child,
    this.badge,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final int? badge;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (badge != null && badge! > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B6E63),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (actionLabel != null && onAction != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF2B6E63),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      actionLabel!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: theme.dividerColor.withValues(alpha: 0.4),
          ),
          child,
        ],
      ),
    );
  }
}

class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock({
    required this.emoji,
    required this.title,
    required this.subtitle,
    this.onTap,
  });
  final String emoji;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 30)),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF2B6E63),
              ),
              child: const Text(
                'Find friends to chat with',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TodaySkeleton extends StatelessWidget {
  const _TodaySkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget block(double h) => Container(
          height: h,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
          ),
        );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        block(120),
        block(140),
        block(100),
      ],
    );
  }
}

class _TodayError extends StatelessWidget {
  const _TodayError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              "Couldn't load your day",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helpers ─────────────────────────────────────────────────────────────────

String _thousands(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return n < 0 ? '-$buf' : buf.toString();
}

String _timeAgo(String iso) {
  final dt = DateTime.tryParse(iso);
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
}
