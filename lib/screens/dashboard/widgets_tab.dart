import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../widgets/db/db.dart';

class WidgetsTab extends StatefulWidget {
  const WidgetsTab({super.key});
  @override
  State<WidgetsTab> createState() => _WidgetsTabState();
}

class _WidgetsTabState extends State<WidgetsTab> {
  bool _loading = true;
  List<Map<String, dynamic>> _widgets = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/widgets/user/installed');
      if (!mounted) return;
      final raw = r.data;
      final list = raw is List
          ? raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _widgets = list;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _remove(int widgetId, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: DbColors.of(ctx).danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final api = context.read<ApiClient>();
      await api.delete('/widgets/$widgetId/uninstall');
      if (!mounted) return;
      _snack('Widget removed');
      _load();
    } catch (_) {
      _snack('Could not remove');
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
        // ── Header ──
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('My Widgets', style: DbType.titleLg.copyWith(color: c.text)),
                  const SizedBox(height: 3),
                  Text(
                    '${_widgets.length} installed',
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            DbButton(
              label: 'Browse',
              icon: LucideIcons.store,
              variant: DbButtonVariant.secondary,
              size: DbButtonSize.sm,
              onPressed: () => Navigator.pushNamed(context, '/marketplace'),
            ),
          ],
        ),
        const SizedBox(height: DbSpace.x4),

        // ── Body ──
        AnimatedSwitcher(
          duration: DbMotion.base,
          switchInCurve: DbMotion.easeOut,
          switchOutCurve: DbMotion.easeIn,
          child: _loading
              ? const Padding(
                  key: ValueKey('loading'),
                  padding: EdgeInsets.only(top: DbSpace.x2),
                  child: DbStatGridSkeleton(count: 4, height: 140),
                )
              : _widgets.isEmpty
                  ? DbEmptyState(
                      key: const ValueKey('empty'),
                      icon: LucideIcons.package,
                      title: 'No widgets yet',
                      body: 'Install widgets from the marketplace to see them here.',
                      actionLabel: 'Browse marketplace',
                      onAction: () => Navigator.pushNamed(context, '/marketplace'),
                    )
                  : GridView.builder(
                      key: const ValueKey('loaded'),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _widgets.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            MediaQuery.of(context).size.width >= 900 ? 3 : 2,
                        mainAxisSpacing: DbSpace.x3,
                        crossAxisSpacing: DbSpace.x3,
                        childAspectRatio: 0.95,
                      ),
                      itemBuilder: (ctx, i) => _WidgetCard(
                        widget: _widgets[i],
                        onRemove: () {
                          final wid = _widgets[i]['widget_id'] ?? _widgets[i]['id'];
                          final name = (_widgets[i]['name'] ?? 'widget').toString();
                          if (wid is num) _remove(wid.toInt(), name);
                        },
                        onOpen: () => Navigator.pushNamed(context, '/marketplace'),
                      ),
                    ),
        ),
      ],
    );
  }
}

class _WidgetCard extends StatelessWidget {
  const _WidgetCard({
    required this.widget,
    required this.onRemove,
    required this.onOpen,
  });
  final Map<String, dynamic> widget;
  final VoidCallback onRemove;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final name = (widget['name'] ?? 'Widget').toString();
    final icon = (widget['icon'] ?? '📦').toString();
    final desc = (widget['description'] ?? '').toString();

    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: DbRadius.rLg,
                ),
                alignment: Alignment.center,
                child: Text(icon, style: const TextStyle(fontSize: 22)),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(LucideIcons.trash2, size: 16),
                color: c.textFaint,
                onPressed: onRemove,
                splashRadius: 18,
                tooltip: 'Remove',
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x2),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.title.copyWith(color: c.text),
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: DbSpace.x1),
            Expanded(
              child: Text(
                desc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DbType.caption.copyWith(color: c.textMuted),
              ),
            ),
          ] else
            const Spacer(),
          GestureDetector(
            onTap: onOpen,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Text(
                    'Open',
                    style: DbType.caption.copyWith(
                      color: c.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Icon(LucideIcons.chevronRight, size: 14, color: c.primary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
