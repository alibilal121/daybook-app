import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});
  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Unblock $name?'),
        content: const Text('They will be able to message you again.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Unblock')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await context.read<ApiClient>().delete('/users/$id/block');
      if (mounted) {
        setState(() => _rows.removeWhere((r) => r['id'] == id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unblocked')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to unblock')),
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
        title: 'No blocked users',
        body: 'People you block will appear here.',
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
                    label: 'Unblock',
                    variant: DbButtonVariant.secondary,
                    size: DbButtonSize.sm,
                    onPressed: () => _unblock((r['id'] as num).toInt(), name),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Blocked users')),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: body,
      ),
    );
  }
}
