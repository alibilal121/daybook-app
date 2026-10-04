import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/db/db.dart';
import '../../widgets/daybook_ui/daybook_ui.dart';
import '../../widgets/daybook_ui/day_skeletons.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Notifications — restyled (same look as Home / Profile).
//
//  • Filter chips: All · Unread (with count) · one chip per category present
//  • Grouped by day: Today · Yesterday · This week · Earlier
//  • Rows in rounded cards: tinted category avatar, bold title when unread,
//    time + blue dot on the right
//  • Swipe ← to delete · swipe → to mark as read (unread rows only)
//  • Pull to refresh everywhere, "all caught up" empty state
//
// Provider calls and action routing are unchanged.
// ═══════════════════════════════════════════════════════════════════════════

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  /// 'all', 'unread', or a category name.
  String _filter = 'all';

  static const _categoryOrder = [
    'learning',
    'social',
    'achievement',
    'system',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().load();
    });
  }

  // ── Category look ────────────────────────────────────────────────────

  IconData _categoryIcon(String c) {
    switch (c) {
      case 'chat':
        return LucideIcons.messageCircle;
      case 'learning':
        return LucideIcons.graduationCap;
      case 'social':
        return LucideIcons.users;
      case 'achievement':
        return LucideIcons.trophy;
      default:
        return LucideIcons.bell;
    }
  }

  Color _categoryColor(String c) {
    switch (c) {
      case 'chat':
        return DayTone.green;
      case 'learning':
        return DayTone.blue;
      case 'social':
        return DayTone.purple;
      case 'achievement':
        return DayTone.amber;
      default:
        return DayTone.gray;
    }
  }

  String _categoryLabel(BuildContext context, String c) {
    switch (c) {
      case 'chat':
        return context.t('nav.chat');
      case 'learning':
        return dayTr(context, 'nav.learning', 'Learning');
      case 'social':
        return dayTr(context, 'notif.social', 'Social');
      case 'achievement':
        return context.t('nav.achievements');
      default:
        return dayTr(context, 'notif.system', 'System');
    }
  }

  // ── Dates ────────────────────────────────────────────────────────────

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// 0 = today, 1 = yesterday, 2 = this week, 3 = earlier.
  int _bucket(DateTime created) {
    final today = _day(DateTime.now());
    final diff = today.difference(_day(created.toLocal())).inDays;
    if (diff <= 0) return 0;
    if (diff == 1) return 1;
    if (diff < 7) return 2;
    return 3;
  }

  String _bucketLabel(BuildContext context, int b) {
    switch (b) {
      case 0:
        return dayTr(context, 'notif.today', 'Today');
      case 1:
        return dayTr(context, 'notif.yesterday', 'Yesterday');
      case 2:
        return dayTr(context, 'notif.thisWeek', 'This week');
      default:
        return dayTr(context, 'notif.earlier', 'Earlier');
    }
  }

  String _time(BuildContext context, DateTime created) {
    final d = created.toLocal();
    final loc = MaterialLocalizations.of(context);
    return _bucket(d) <= 1
        ? loc.formatTimeOfDay(TimeOfDay.fromDateTime(d))
        : loc.formatShortMonthDay(d);
  }

  // ── Build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        foregroundColor: c.text,
        title: Text(
          context.t('notif.notifications'),
          style: DbType.title.copyWith(
            color: c.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          Consumer<NotificationProvider>(
            builder: (context, n, _) => n.unreadCount > 0
                ? TextButton(
              onPressed: n.markAllRead,
              child: Text(
                context.t('auto.mark_all'),
                style: DbType.body.copyWith(
                  color: c.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, n, _) {
          if (n.loading && n.items.isEmpty) {
            return const NotificationsSkeleton();
          }

          // Chat has its own tab + unread badge, so chat notifications
          // are not listed here.
          final all =
              n.items.where((i) => i.category != 'chat').toList();
          final unreadHere = all.where((i) => i.isUnread == true).length;
          final present = <String>{
            for (final i in all) (i.category as String? ?? 'system'),
          };
          final categories = [
            for (final cat in _categoryOrder)
              if (present.contains(cat)) cat,
            for (final cat in present)
              if (!_categoryOrder.contains(cat)) cat,
          ];
          // A category filter that no longer has items falls back to All.
          final filter = (_filter == 'all' ||
              _filter == 'unread' ||
              present.contains(_filter))
              ? _filter
              : 'all';

          final visible = all.where((i) {
            if (filter == 'unread') return i.isUnread == true;
            if (filter != 'all') return i.category == filter;
            return true;
          }).toList();

          final groups = <int, List<dynamic>>{};
          for (final i in visible) {
            groups.putIfAbsent(_bucket(i.createdAt), () => []).add(i);
          }
          final bucketKeys = groups.keys.toList()..sort();

          final bottom = MediaQuery.paddingOf(context).bottom;

          return RefreshIndicator(
            onRefresh: n.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(16, 4, 16, bottom + 32),
              children: [
                if (all.isNotEmpty)
                  _Filters(
                    selected: filter,
                    unread: unreadHere,
                    categories: categories,
                    labelFor: (cat) => _categoryLabel(context, cat),
                    colorFor: _categoryColor,
                    onSelect: (f) => setState(() => _filter = f),
                  ),
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: DayEmpty(
                      icon: filter == 'unread'
                          ? LucideIcons.checkCheck
                          : LucideIcons.bellOff,
                      tint: filter == 'unread' ? DayTone.green : DayTone.gray,
                      title: filter == 'unread'
                          ? dayTr(context, 'notif.allCaughtUp',
                          "You're all caught up")
                          : context.t('auto.no_notifications_yet'),
                      subtitle: dayTr(
                          context,
                          'notif.emptyHint',
                          'Lessons, friends and achievements will show up here.'),
                    ),
                  )
                else
                  for (final b in bucketKeys) ...[
                    Padding(
                      padding:
                      const EdgeInsetsDirectional.fromSTEB(6, 18, 6, 8),
                      child: Text(
                        _bucketLabel(context, b),
                        style: DbType.body.copyWith(
                          color: c.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    DaySurface(
                      child: Column(
                        children: [
                          for (var k = 0; k < groups[b]!.length; k++) ...[
                            if (k > 0)
                              Divider(height: 1, color: c.border, indent: 70),
                            _row(context, n, groups[b]![k]),
                          ],
                        ],
                      ),
                    ),
                  ],
                if (visible.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      dayTr(context, 'notif.swipeHint',
                          'Swipe left to delete · right to mark as read'),
                      style: DbType.caption.copyWith(color: c.textFaint),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, NotificationProvider n, dynamic item) {
    final c = DbColors.of(context);
    final bool isUnread = item.isUnread == true;
    final String category = (item.category as String?) ?? 'system';
    final String? icon = item.icon as String?;
    final String? body = item.body as String?;
    final tint = _categoryColor(category);

    Widget swipeBg({
      required Color color,
      required IconData icon,
      required String label,
      required AlignmentDirectional align,
    }) {
      return Container(
        color: color,
        alignment: align,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: DbType.caption.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    final deleteBg = swipeBg(
      color: c.danger,
      icon: LucideIcons.trash2,
      label: context.t('common.delete'),
      align: AlignmentDirectional.centerEnd,
    );
    final readBg = swipeBg(
      color: c.primary,
      icon: LucideIcons.checkCheck,
      label: dayTr(context, 'notif.markRead', 'Read'),
      align: AlignmentDirectional.centerStart,
    );

    return Dismissible(
      key: ValueKey(item.id),
      direction: isUnread
          ? DismissDirection.horizontal
          : DismissDirection.endToStart,
      background: isUnread ? readBg : deleteBg,
      secondaryBackground: isUnread ? deleteBg : null,
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          n.markRead(item.id);
          return false; // mark as read, keep the row
        }
        return true;
      },
      onDismissed: (_) => n.remove(item.id),
      child: Material(
        color: isUnread
            ? c.primary.withValues(alpha: 0.05)
            : Colors.transparent,
        child: InkWell(
          onTap: () {
            if (isUnread) n.markRead(item.id);
            // Action routing
            final String? url = item.actionUrl as String?;
            if (url != null && url.isNotEmpty) {
              _routeByUrl(context, url);
            }
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: icon != null && icon.isNotEmpty
                      ? Text(icon, style: const TextStyle(fontSize: 21))
                      : Icon(_categoryIcon(category), color: tint, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              '${item.title}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.body.copyWith(
                                color: c.text,
                                fontWeight: isUnread
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _time(context, item.createdAt as DateTime),
                                style: DbType.caption.copyWith(
                                  color:
                                  isUnread ? c.primary : c.textFaint,
                                  fontWeight: isUnread
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              if (isUnread) ...[
                                const SizedBox(height: 6),
                                Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: c.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      if (body != null && body.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: DbType.caption.copyWith(
                            color: c.textMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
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

  void _routeByUrl(BuildContext context, String url) {
    // Strip "/app/" prefix if present
    var path = url.startsWith('/app') ? url.substring(4) : url;
    // Drop query/fragment (e.g. "?messageId=5"); routes are matched by name.
    final cut = path.indexOf(RegExp(r'[?#]'));
    if (cut >= 0) path = path.substring(0, cut);
    // Chat thread
    final chatMatch = RegExp(r'^/chat/(\d+)').firstMatch(path);
    if (chatMatch != null) {
      final id = int.tryParse(chatMatch.group(1) ?? '');
      if (id != null) {
        Navigator.pushNamed(
          context,
          '/chat/thread',
          arguments: {'chatId': id},
        );
      }
      return;
    }
    // Any other category (learning, social, achievement, system) — try the
    // path as a named route directly. Guarded because actionUrl is
    // server-supplied and may not match a known route; the app has no
    // onUnknownRoute handler, so an unmatched pushNamed throws instead of
    // failing quietly.
    if (path.isEmpty) return;
    try {
      Navigator.pushNamed(context, path);
    } catch (e) {
      debugPrint('notification route "$path" failed: $e');
    }
  }
}

// ── Filter chips ─────────────────────────────────────────────────────────

class _Filters extends StatelessWidget {
  const _Filters({
    required this.selected,
    required this.unread,
    required this.categories,
    required this.labelFor,
    required this.colorFor,
    required this.onSelect,
  });
  final String selected;
  final int unread;
  final List<String> categories;
  final String Function(String) labelFor;
  final Color Function(String) colorFor;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          _Chip(
            label: dayTr(context, 'notif.all', 'All'),
            selected: selected == 'all',
            tint: c.primary,
            onTap: () => onSelect('all'),
          ),
          _Chip(
            label: dayTr(context, 'notif.unread', 'Unread'),
            count: unread,
            selected: selected == 'unread',
            tint: c.primary,
            onTap: () => onSelect('unread'),
          ),
          for (final cat in categories)
            _Chip(
              label: labelFor(cat),
              dot: colorFor(cat),
              selected: selected == cat,
              tint: c.primary,
              onTap: () => onSelect(cat),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.tint,
    required this.onTap,
    this.count = 0,
    this.dot,
  });
  final String label;
  final bool selected;
  final Color tint;
  final VoidCallback onTap;
  final int count;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final fg = selected ? Colors.white : c.text;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: DayPressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? tint : c.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: selected ? tint : c.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dot != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                ],
                Text(
                  label,
                  style: DbType.body.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    constraints: const BoxConstraints(minWidth: 20),
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.25)
                          : tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
