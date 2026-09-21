import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../widgets/db/db.dart';

class WorkTab extends StatefulWidget {
  const WorkTab({super.key});
  @override
  State<WorkTab> createState() => _WorkTabState();
}

class _WorkTabState extends State<WorkTab> {
  static const _why =
      "I got into this field to build things that make people's daily lives "
      "noticeably better — not just shinier.";

  final _newWinCtrl = TextEditingController();
  final _tomorrowCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _wins = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _newWinCtrl.dispose();
    _tomorrowCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiClient>();
      final results = await Future.wait([
        _safe(api, '/wins'),
        _safe(api, '/settings'),
      ]);
      if (!mounted) return;
      final winsRaw = results[0];
      final settingsRaw = results[1];
      List<Map<String, dynamic>> wins = [];
      if (winsRaw is List) {
        wins = winsRaw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      final settings = settingsRaw is Map
          ? Map<String, dynamic>.from(settingsRaw as Map<String, dynamic>)
          : <String, dynamic>{};
      setState(() {
        _wins = wins;
        _tomorrowCtrl.text = (settings['tomorrow_priority'] ?? '').toString();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<dynamic> _safe(ApiClient api, String path) async {
    try {
      return (await api.get(path)).data;
    } catch (_) {
      return null;
    }
  }

  Future<void> _addWin() async {
    final text = _newWinCtrl.text.trim();
    if (text.isEmpty) return;
    try {
      final api = context.read<ApiClient>();
      await api.post('/wins', data: {'text': text});
      _newWinCtrl.clear();
      _snack('Win logged');
      _load();
    } catch (_) {
      _snack('Could not log win');
    }
  }

  Future<void> _deleteWin(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this win?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: DbColors.of(ctx).danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final api = context.read<ApiClient>();
      await api.delete('/wins/$id');
      if (!mounted) return;
      setState(() => _wins.removeWhere((w) => w['id'] == id));
    } catch (_) {
      _snack('Delete failed');
    }
  }

  Future<void> _savePriority() async {
    setState(() => _saving = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/settings', data: {
        'key': 'tomorrow_priority',
        'value': _tomorrowCtrl.text,
      });
      _snack('Priority saved');
    } catch (_) {
      _snack('Failed to save');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return ListView(
      padding: const EdgeInsets.all(DbSpace.x4),
      children: [
        // ── Why card — the emotional hero of this tab ──
        DbCard(
          color: c.primary,
          borderColor: c.primary,
          padding: const EdgeInsets.all(DbSpace.x5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.sparkles,
                      size: 16, color: Colors.white.withValues(alpha: 0.8)),
                  const SizedBox(width: DbSpace.x2),
                  Text(
                    'WHY I AM HERE',
                    style: DbType.label.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DbSpace.x3),
              Text(
                _why,
                style: DbType.bodyLg.copyWith(color: Colors.white, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: DbSpace.x4),

        // ── Log a win ──
        _Card(
          icon: LucideIcons.sparkles,
          iconColor: c.warning,
          title: 'Log a small win',
          subtitle: 'Small moments add up',
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newWinCtrl,
                  decoration:
                      const InputDecoration(hintText: 'What went well today?'),
                ),
              ),
              const SizedBox(width: DbSpace.x2),
              IconButton.filled(
                onPressed: _addWin,
                icon: const Icon(LucideIcons.plus, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: c.primary,
                  foregroundColor: c.primaryFg,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(borderRadius: DbRadius.rLg),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DbSpace.x3),

        // ── Tomorrow's priority ──
        _Card(
          icon: LucideIcons.crosshair,
          iconColor: c.primary,
          title: "Tomorrow's one priority",
          subtitle: 'Focus on what matters most',
          child: Column(
            children: [
              TextField(
                controller: _tomorrowCtrl,
                decoration: const InputDecoration(
                    hintText: 'What matters tomorrow?'),
              ),
              const SizedBox(height: DbSpace.x3),
              DbButton(
                label: _saving ? 'Saving...' : 'Save priority',
                variant: DbButtonVariant.secondary,
                loading: _saving,
                expand: true,
                onPressed: _saving ? null : _savePriority,
              ),
            ],
          ),
        ),
        const SizedBox(height: DbSpace.x3),

        // ── Recent wins ──
        DbCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    DbSpace.x5, DbSpace.x4, DbSpace.x5, DbSpace.x3),
                child: Row(
                  children: [
                    Text(
                      'Recent wins',
                      style: DbType.title.copyWith(color: c.text),
                    ),
                    const Spacer(),
                    Text(
                      '${_wins.length}',
                      style: DbType.caption.copyWith(color: c.textFaint),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.border),
              AnimatedSwitcher(
                duration: DbMotion.base,
                switchInCurve: DbMotion.easeOut,
                switchOutCurve: DbMotion.easeIn,
                child: _loading
                    ? const Padding(
                        key: ValueKey('loading'),
                        padding: EdgeInsets.all(DbSpace.x4),
                        child: DbListSkeleton(rows: 3, showAvatar: false),
                      )
                    : _wins.isEmpty
                        ? Padding(
                            key: const ValueKey('empty'),
                            padding: const EdgeInsets.symmetric(
                                vertical: DbSpace.x2),
                            child: DbEmptyState(
                              icon: LucideIcons.sparkles,
                              title: 'No wins logged yet',
                              body: 'Add your first one above.',
                            ),
                          )
                        : Column(
                            key: const ValueKey('loaded'),
                            children: [
                              for (var i = 0;
                                  i < _wins.length && i < 10;
                                  i++) ...[
                                if (i > 0)
                                  Divider(
                                      height: 1,
                                      color: c.border,
                                      indent: DbSpace.x5,
                                      endIndent: DbSpace.x5),
                                _WinRow(
                                  win: _wins[i],
                                  onDelete: () {
                                    final id = _wins[i]['id'];
                                    if (id is num) _deleteWin(id.toInt());
                                  },
                                ),
                              ],
                            ],
                          ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: DbSpace.x2),
              Text(title, style: DbType.title.copyWith(color: c.text)),
            ],
          ),
          const SizedBox(height: 3),
          Text(subtitle, style: DbType.caption.copyWith(color: c.textMuted)),
          const SizedBox(height: DbSpace.x3),
          child,
        ],
      ),
    );
  }
}

class _WinRow extends StatelessWidget {
  const _WinRow({required this.win, required this.onDelete});
  final Map<String, dynamic> win;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final text = (win['text'] ?? win['body'] ?? '').toString();
    final createdAt = win['created_at']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x5, vertical: DbSpace.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: c.primarySubtle,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(LucideIcons.check, size: 14, color: c.primary),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: DbType.body.copyWith(color: c.text)),
                if (createdAt != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    _shortDate(createdAt),
                    style: DbType.caption.copyWith(color: c.textFaint),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.trash2, size: 16),
            color: c.textFaint,
            onPressed: onDelete,
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  static String _shortDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${m[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}
