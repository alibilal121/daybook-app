import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

/// Small button that toggles blocking a user.
/// Drop it anywhere you show another user's info.
class BlockUserButton extends StatefulWidget {
  const BlockUserButton({
    super.key,
    required this.userId,
    required this.username,
    this.compact = false,
  });
  final int userId;
  final String username;
  final bool compact;

  @override
  State<BlockUserButton> createState() => _BlockUserButtonState();
}

class _BlockUserButtonState extends State<BlockUserButton> {
  bool _blocked = false;
  bool _busy = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/users/${widget.userId}/is-blocked');
      if (mounted) {
        setState(() {
          _blocked = r.data?['blocking'] == true;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (!_blocked) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Block ${widget.username}?'),
          content: const Text(
              'They will not be able to message you. You can unblock anytime.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Block')),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      if (_blocked) {
        await api.delete('/users/${widget.userId}/block');
        if (mounted) setState(() => _blocked = false);
        _snack('Unblocked');
      } else {
        await api.post('/users/${widget.userId}/block');
        if (mounted) setState(() => _blocked = true);
        _snack('Blocked');
      }
    } catch (e) {
      _snack('Failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();

    if (widget.compact) {
      return IconButton(
        icon: Icon(
          _blocked ? LucideIcons.shield : LucideIcons.ban,
          color: _blocked ? Colors.red : Colors.grey,
        ),
        onPressed: _busy ? null : _toggle,
        tooltip: _blocked ? 'Unblock' : 'Block',
      );
    }

    return OutlinedButton.icon(
      icon: Icon(_blocked ? LucideIcons.shield : LucideIcons.ban, size: 16),
      label: Text(_blocked ? 'Unblock' : 'Block'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _blocked ? Colors.red : Colors.grey.shade700,
        side: BorderSide(
            color: _blocked ? Colors.red.shade200 : Colors.grey.shade300),
      ),
      onPressed: _busy ? null : _toggle,
    );
  }
}
