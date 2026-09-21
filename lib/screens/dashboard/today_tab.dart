import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import '../../widgets/db/db.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
    Widget child;
    if (_loading) {
      child = const _TodaySkeleton(key: ValueKey('loading'));
    } else if (_error || _data == null) {
      child = _TodayError(key: const ValueKey('error'), onRetry: _load);
    } else {
      child = RefreshIndicator(
        key: const ValueKey('body'),
        onRefresh: _load,
        child: _TodayBody(data: _data!, schoolContinue: _schoolContinue),
      );
    }
    return AnimatedSwitcher(
      duration: DbMotion.base,
      switchInCurve: DbMotion.easeOut,
      switchOutCurve: DbMotion.easeIn,
      child: child,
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
    final c = DbColors.of(context);
    final streak = (progress['streak'] as num?)?.toInt() ?? 0;
    final xp = (progress['totalXp'] as num?)?.toInt() ?? 0;
    final gems = (progress['gems'] as num?)?.toInt() ?? 0;
    final hearts = (progress['hearts'] as num?)?.toInt() ?? 0;
    final heartsMax = (progress['hearts_max'] as num?)?.toInt() ?? 5;

    final cards = [
      _StatCard(
        icon: LucideIcons.flame,
        iconColor: c.accent,
        label: 'Streak',
        value: '$streak',
        unit: streak == 1 ? 'day' : 'days',
      ),
      _StatCard(
        icon: LucideIcons.zap,
        iconColor: c.warning,
        label: 'XP',
        value: _thousands(xp),
      ),
      _StatCard(
        icon: LucideIcons.gem,
        iconColor: c.info,
        label: 'Gems',
        value: _thousands(gems),
      ),
      _StatCard(
        icon: LucideIcons.heart,
        iconColor: c.danger,
        label: 'Hearts',
        value: '$hearts',
        unit: '/ $heartsMax',
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 720 ? 4 : 2;
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: DbSpace.x3,
          crossAxisSpacing: DbSpace.x3,
          childAspectRatio: 2.0,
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
    this.unit,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.label.copyWith(color: c.textFaint),
                ),
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.display.copyWith(
                    color: c.text,
                    fontSize: 22,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 4),
                Text(
                  unit!,
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
              ],
            ],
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
    final c = DbColors.of(context);
    final done = (goal['done'] as num?)?.toInt() ?? 0;
    final target = (goal['target'] as num?)?.toInt() ?? 0;
    if (target == 0) return const SizedBox.shrink();

    final pct = (done / target).clamp(0.0, 1.0);
    final remaining = (target - done).clamp(0, target);

    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Row(
        children: [
          // Circular progress
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 56, height: 56,
                  child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm),
                ),
                Text(
                  '$done',
                  style: DbType.titleLg.copyWith(color: c.text),
                ),
              ],
            ),
          ),
          const SizedBox(width: DbSpace.x4),

          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Today's goal",
                  style: DbType.title.copyWith(color: c.text),
                ),
                const SizedBox(height: 3),
                Text(
                  done >= target
                      ? 'Completed — nice work.'
                      : '$remaining more lesson${remaining == 1 ? "" : "s"} to go',
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),

          // Target count
          Text(
            '$done / $target',
            style: DbType.numeric.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: c.textMuted,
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
    if (lesson == null) return const SizedBox.shrink();
    final c = DbColors.of(context);

    final title =
        (lesson!['title'] ?? lesson!['name'] ?? 'Continue learning').toString();
    final course = lesson!['courseName']?.toString();
    final progress = (lesson!['progress'] as num?)?.toDouble() ?? 0;
    final lessonId = lesson!['id']?.toString();

    return DbCard(
      onTap: lessonId == null
          ? null
          : () => Navigator.pushNamed(
                context,
                '/lessons',
                arguments: {
                  'lessonId': lessonId,
                  'lessonTitle': title,
                },
              ),
      color: c.primary,
      borderColor: c.primary,
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.circlePlay,
                  size: 18, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                'CONTINUE',
                style: DbType.label.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 10.5,
                ),
              ),
              const Spacer(),
              Icon(LucideIcons.arrowRight,
                  size: 18, color: Colors.white.withValues(alpha: 0.9)),
            ],
          ),
          const SizedBox(height: DbSpace.x3),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: DbType.titleLg.copyWith(
              color: Colors.white,
              fontSize: 18,
            ),
          ),
          if (course != null && course.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              course,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DbType.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
          ],
          if (progress > 0) ...[
            const SizedBox(height: DbSpace.x4),
            ClipRRect(
              borderRadius: DbRadius.rPill,
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.22),
                valueColor:
                    AlwaysStoppedAnimation(Colors.white.withValues(alpha: 0.95)),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${(progress * 100).round()}% complete',
              style: DbType.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 11,
              ),
            ),
          ],
        ],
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
    final c = DbColors.of(context);
    final kind = data['kind']?.toString();
    if (kind == 'not_enrolled' || kind == 'all_complete') {
      return const SizedBox.shrink();
    }

    final lessonId = data['lesson_id']?.toString();
    final lessonTitle =
        (data['lesson_title'] ?? data['lessonTitle'] ?? 'Continue lesson')
            .toString();
    final unitTitle = data['unit_title']?.toString();
    final subjectName = data['subject_name']?.toString();
    final subjectColor = data['subject_color']?.toString();

    final accent = _parseHex(subjectColor) ?? const Color(0xFF3B82F6);

    return DbCard(
      onTap: lessonId == null
          ? null
          : () => Navigator.pushNamed(
                context,
                '/school/lessons/$lessonId',
              ),
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: DbRadius.rMd,
                ),
                alignment: Alignment.center,
                child: Icon(LucideIcons.graduationCap, size: 16, color: accent),
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CONTINUE SCHOOL',
                      style: DbType.label.copyWith(color: c.textFaint),
                    ),
                    if (subjectName != null && subjectName.isNotEmpty)
                      Text(
                        subjectName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(color: c.textMuted),
                      ),
                  ],
                ),
              ),
              Icon(LucideIcons.arrowRight,
                  size: 18, color: c.textMuted),
            ],
          ),
          const SizedBox(height: DbSpace.x3),
          Text(
            lessonTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: DbType.titleLg.copyWith(color: c.text),
          ),
          if (unitTitle != null && unitTitle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              unitTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DbType.caption.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

Color? _parseHex(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  var h = hex.replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  final n = int.tryParse(h, radix: 16);
  return n == null ? null : Color(n);
}

// ── Activity feed ───────────────────────────────────────────────────────────

class _FeedCard extends StatelessWidget {
  const _FeedCard({required this.items});
  final List items;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return _Card(
      title: 'Recent activity',
      icon: LucideIcons.sparkles,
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
                    Divider(height: 1, color: c.border, indent: DbSpace.x5, endIndent: DbSpace.x5),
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
    final c = DbColors.of(context);
    final icon = (item['icon'] ?? '✨').toString();
    final username = (item['username'] ?? '').toString();
    final title = (item['title'] ?? '').toString();
    final subtitle = item['subtitle']?.toString();
    final createdAt = item['createdAt']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x5, vertical: DbSpace.x2 + 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: DbRadius.rMd,
            ),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: DbType.body.copyWith(color: c.text, fontSize: 13),
                    children: [
                      TextSpan(
                        text: username,
                        style: const TextStyle(fontWeight: FontWeight.w700),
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
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
                if (createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    _timeAgo(createdAt),
                    style: DbType.label.copyWith(color: c.textFaint, fontSize: 10),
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
    final c = DbColors.of(context);
    return _Card(
      title: 'Recent chats',
      icon: LucideIcons.messageCircle,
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
                    Divider(height: 1, color: c.border, indent: DbSpace.x5, endIndent: DbSpace.x5),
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
    final c = DbColors.of(context);
    final id = chat['id'];
    final title = (chat['title'] ?? '?').toString();
    final preview = chat['lastMessagePreview']?.toString() ?? 'No messages';
    final unread = (chat['unreadCount'] as num?)?.toInt() ?? 0;
    final lastAt = chat['lastMessageAt']?.toString();
    final initial = title.isNotEmpty ? title[0].toUpperCase() : '?';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: id == null
            ? null
            : () => Navigator.pushNamed(
                  context,
                  '/chat/thread',
                  arguments: {'chatId': id},
                ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x5, vertical: DbSpace.x3,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: c.primarySubtle,
                child: Text(
                  initial,
                  style: DbType.title.copyWith(color: c.primary),
                ),
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.title.copyWith(color: c.text),
                          ),
                        ),
                        if (lastAt != null)
                          Text(
                            _timeAgo(lastAt),
                            style: DbType.label.copyWith(
                              color: c.textFaint,
                              fontSize: 10,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.caption.copyWith(color: c.textMuted),
                          ),
                        ),
                        if (unread > 0) ...[
                          const SizedBox(width: DbSpace.x2),
                          DbPill(
                            label: '$unread',
                            color: c.primary,
                            filled: true,
                          ),
                        ],
                      ],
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

// ── Quick links ─────────────────────────────────────────────────────────────

class _QuickLinks extends StatelessWidget {
  const _QuickLinks({required this.pendingRequests});
  final int pendingRequests;

  @override
  Widget build(BuildContext context) {
    // Mirrors React TodayTab.jsx QuickLink list (13 tiles, exact order)
    final links = [
      _QL(LucideIcons.graduationCap, 'School Curriculum', 'Ministerial exam prep',
          '/school', null),
      _QL(LucideIcons.bookOpen, 'Learn', 'Courses & lessons', '/learn', null),
      _QL(LucideIcons.target, 'Practice', 'Sharpen your skills', '/practice', null),
      _QL(LucideIcons.messagesSquare, 'Roleplay', 'Practice conversations',
          '/practice/roleplay', null),
      _QL(LucideIcons.trophy, 'Leaderboard', 'See your rank',
          '/gamification/leaderboard', null),
      _QL(LucideIcons.zap, 'Quests', 'Earn bonus XP', '/gamification/quests', null),
      _QL(LucideIcons.shoppingBag, 'Shop', 'Spend your gems',
          '/gamification/shop', null),
      _QL(LucideIcons.languages, 'Vocabulary', 'Saved words',
          '/learn/vocabulary', null),
      _QL(LucideIcons.bookmark, 'Stories', 'Read & listen', '/learn/stories', null),
      _QL(LucideIcons.award, 'Achievements', 'Your badges',
          '/learn/achievements', null),
      _QL(LucideIcons.users, 'Friends', 'Compare progress', '/social',
          pendingRequests > 0 ? pendingRequests : null),
      _QL(LucideIcons.rss, 'Activity', 'Friend updates', '/social/feed', null),
      _QL(LucideIcons.userCircle, 'Profile', 'Stats & settings', '/profile', null),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DbSectionHeader(title: 'Jump to'),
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
                mainAxisSpacing: DbSpace.x3,
                crossAxisSpacing: DbSpace.x3,
                childAspectRatio: 2.4,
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
  const _QL(this.icon, this.label, this.sub, this.route, this.badge);
  final IconData icon;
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
    final c = DbColors.of(context);
    return DbCard(
      onTap: () => Navigator.pushNamed(context, link.route),
      padding: const EdgeInsets.all(DbSpace.x3),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: c.primarySubtle,
              borderRadius: DbRadius.rMd,
            ),
            alignment: Alignment.center,
            child: Icon(link.icon, size: 18, color: c.primary),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        link.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.title.copyWith(
                          color: c.text,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    if (link.badge != null && link.badge! > 0) ...[
                      const SizedBox(width: 6),
                      DbPill(
                        label: '${link.badge}',
                        color: c.primary,
                        filled: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  link.sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
        ],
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
    final c = DbColors.of(context);
    return DbCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x5, DbSpace.x4, DbSpace.x3, DbSpace.x3,
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: c.textMuted),
                const SizedBox(width: DbSpace.x2),
                Text(
                  title,
                  style: DbType.title.copyWith(color: c.text),
                ),
                if (badge != null && badge! > 0) ...[
                  const SizedBox(width: DbSpace.x2),
                  DbPill(label: '$badge', color: c.primary, filled: true),
                ],
                const Spacer(),
                if (actionLabel != null && onAction != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding:
                          const EdgeInsets.symmetric(horizontal: DbSpace.x2),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      actionLabel!,
                      style: DbType.caption.copyWith(
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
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
    // emoji is now ignored in favor of a proper icon — but the parameter
    // stays so existing call sites compile.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x5),
      child: DbEmptyState(
        icon: LucideIcons.messageSquare,
        title: title,
        body: subtitle,
        actionLabel: onTap != null ? 'Open' : null,
        onAction: onTap,
      ),
    );
  }
}

class _TodaySkeleton extends StatelessWidget {
  const _TodaySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        DbStatGridSkeleton(count: 4, height: 76),
        SizedBox(height: DbSpace.x4),
        DbCourseCardSkeleton(),
        SizedBox(height: DbSpace.x4),
        DbCourseCardSkeleton(),
        SizedBox(height: DbSpace.x5),
        DbListSkeleton(rows: 4, showAvatar: false),
        SizedBox(height: DbSpace.x4),
        DbListSkeleton(rows: 3),
      ],
    );
  }
}

class _TodayError extends StatelessWidget {
  const _TodayError({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DbEmptyState(
      icon: LucideIcons.cloudOff,
      title: "Couldn't load your day",
      body: 'Check your connection and try again.',
      actionLabel: 'Retry',
      onAction: onRetry,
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
