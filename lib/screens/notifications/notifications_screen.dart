import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().load();
    });
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${d.day}/${d.month}';
  }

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
        return LucideIcons.settings;
    }
  }

  Color _categoryColor(String c, ColorScheme cs) {
    switch (c) {
      case 'chat':
        return Colors.green;
      case 'learning':
        return Colors.blue;
      case 'social':
        return Colors.purple;
      case 'achievement':
        return Colors.amber.shade700;
      default:
        return cs.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('notif.notifications')),
        actions: [
          Consumer<NotificationProvider>(
            builder: (context, n, _) => n.unreadCount > 0
                ? TextButton(
                    onPressed: n.markAllRead,
                    child: Text(context.t('auto.mark_all')),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, n, _) {
          if (n.loading && n.items.isEmpty) {
            return const Center(child: DbPageShimmer(rows: 6, showAvatar: true));
          }
          if (n.items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(context.t('auto.no_notifications_yet')),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: n.load,
            child: ListView.separated(
              itemCount: n.items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final item = n.items[i];
                final isUnread = item.isUnread;
                return Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(LucideIcons.trash2, color: Colors.white),
                  ),
                  onDismissed: (_) => n.remove(item.id),
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _categoryColor(item.category, theme.colorScheme)
                            .withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: item.icon != null && item.icon!.isNotEmpty
                          ? Text(item.icon!,
                              style: const TextStyle(fontSize: 20))
                          : Icon(_categoryIcon(item.category),
                              color: _categoryColor(
                                  item.category, theme.colorScheme),
                              size: 20),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight:
                            isUnread ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    subtitle: item.body != null
                        ? Text(item.body!,
                            maxLines: 2, overflow: TextOverflow.ellipsis)
                        : null,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(_timeAgo(item.createdAt),
                            style: const TextStyle(fontSize: 11)),
                        if (isUnread) ...[
                          const SizedBox(height: 4),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    tileColor: isUnread
                        ? theme.colorScheme.primaryContainer
                            .withValues(alpha: 0.15)
                        : null,
                    onTap: () {
                      if (isUnread) n.markRead(item.id);
                      // Action routing
                      final url = item.actionUrl;
                      if (url != null && url.isNotEmpty) {
                        _routeByUrl(context, url);
                      }
                    },
                  ),
                );
              },
            ),
          );
        },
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
    // path as a named route directly. Previously this silently did nothing
    // for every non-chat notification, so tapping them had no effect.
    // Guarded because actionUrl is server-supplied and may not match a
    // known route; the app has no onUnknownRoute handler, so an unmatched
    // pushNamed throws instead of failing quietly.
    if (path.isEmpty) return;
    try {
      Navigator.pushNamed(context, path);
    } catch (e) {
      debugPrint('notification route "$path" failed: $e');
    }
  }
}
