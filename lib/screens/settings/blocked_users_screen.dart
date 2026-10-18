import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});
  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  final Set<int> _unblocking = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/users/blocked');
      final list = r.data is List ? r.data as List : (r.data?['blocked'] ?? []);
      if (mounted) {
        setState(() {
          _rows = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _unblock(int id, String name) async {
    // Guard against double-tap: dialog is async, so a second tap on the
    // same row before the first confirm/dismiss (or while the delete
    // request is in flight) could fire two overlapping unblock calls.
    if (_unblocking.contains(id)) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('ui.unblock', {'v0': (name).toString()})),
        content: Text(context.t('auto.they_will_be_able_to_message_you_again')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.t('common.cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.t('auto.unblock'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _unblocking.add(id));
    try {
      await context.read<ApiClient>().delete('/users/$id/block');
      if (mounted) {
        setState(() {
          _rows.removeWhere((r) => r['id'] == id);
          _unblocking.remove(id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('chat.unblocked'))),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _unblocking.remove(id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('chat.failedUnblock'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    Widget body;
    if (_loading) {
      body = const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.all(DbSpace.x5),
        child: DbListSkeleton(rows: 6),
      );
    } else if (_rows.isEmpty) {
      body = DbEmptyState(
        key: const ValueKey('empty'),
        icon: LucideIcons.userX,
        title: context.t('chat.noBlockedUsers'),
        body: context.t('auto.people_you_block_will_appear_here'),
      );
    } else {
      body = RefreshIndicator(
        key: const ValueKey('loaded'),
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
          itemCount: _rows.length,
          separatorBuilder: (_, __) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
            child: Divider(height: 1, color: c.border),
          ),
          itemBuilder: (context, i) {
            final r = _rows[i];
            final name = (r['username'] ?? 'User').toString();
            final email = r['email']?.toString();
            final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DbSpace.x5, vertical: DbSpace.x3,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: c.danger.withValues(alpha: 0.12),
                    child: Text(
                      initial,
                      style: DbType.title.copyWith(color: c.danger),
                    ),
                  ),
                  const SizedBox(width: DbSpace.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(name, style: DbType.title.copyWith(color: c.text)),
                        if (email != null) ...[
                          const SizedBox(height: 2),
                          Text(email, style: DbType.caption.copyWith(color: c.textMuted)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: DbSpace.x2),
                  DbButton(
                    label: context.t('auto.unblock'),
                    variant: DbButtonVariant.secondary,
                    size: DbButtonSize.sm,
                    loading: _unblocking.contains((r['id'] as num).toInt()),
                    onPressed: _unblocking.contains((r['id'] as num).toInt())
                        ? null
                        : () => _unblock((r['id'] as num).toInt(), name),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t('auto.blocked_users'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: body,
      ),
    );
  }
}
