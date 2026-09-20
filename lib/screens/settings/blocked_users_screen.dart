import 'package:flutter/material.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Blocked users')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
          : _rows.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.person_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No blocked users',
                            style: TextStyle(fontSize: 16)),
                        SizedBox(height: 8),
                        Text(
                          'People you block will appear here.',
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final r = _rows[i];
                      final name = (r['username'] ?? 'User').toString();
                      final initial =
                          name.isNotEmpty ? name[0].toUpperCase() : '?';
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.red.shade50,
                          child: Text(initial,
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontWeight: FontWeight.bold,
                              )),
                        ),
                        title: Text(name),
                        subtitle: r['email'] != null
                            ? Text(r['email'].toString())
                            : null,
                        trailing: OutlinedButton(
                          onPressed: () =>
                              _unblock((r['id'] as num).toInt(), name),
                          child: const Text('Unblock'),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
