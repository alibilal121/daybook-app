import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

class WidgetsTab extends StatefulWidget {
  const WidgetsTab({super.key});
  @override
  State<WidgetsTab> createState() => _WidgetsTabState();
}

class _WidgetsTabState extends State<WidgetsTab> {
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const surface = Color(0xFFFFFFFF);
  static const primary = Color(0xFF059669);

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
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Header ──
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'My Widgets',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_widgets.length} installed',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: slate,
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/marketplace'),
              icon: const Icon(Icons.storefront_outlined, size: 15),
              label: const Text('Browse'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF3F3F46),
                side: const BorderSide(color: line),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ── Body ──
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_widgets.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: line),
            ),
            child: Column(
              children: [
                const Icon(Icons.inventory_2_outlined,
                    size: 56, color: Color(0xFFE4E4E7)),
                const SizedBox(height: 16),
                const Text(
                  'No widgets yet',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Install widgets from the marketplace to see them here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: slate),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/marketplace'),
                  icon: const Icon(Icons.storefront_outlined, size: 16),
                  label: const Text('Browse marketplace'),
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _widgets.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.of(context).size.width >= 900 ? 3 : 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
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
    final name = (widget['name'] ?? 'Widget').toString();
    final icon = (widget['icon'] ?? '📦').toString();
    final desc = (widget['description'] ?? '').toString();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _WidgetsTabState.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _WidgetsTabState.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F4F5),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(icon, style: const TextStyle(fontSize: 22)),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 16),
                color: const Color(0xFFD4D4D8),
                onPressed: onRemove,
                splashRadius: 18,
                tooltip: 'Remove',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              color: _WidgetsTabState.ink,
            ),
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                desc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: _WidgetsTabState.slate,
                ),
              ),
            ),
          ] else
            const Spacer(),
          GestureDetector(
            onTap: onOpen,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0xFFF4F4F5)),
                ),
              ),
              child: Row(
                children: const [
                  Text(
                    'Open',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _WidgetsTabState.primary,
                    ),
                  ),
                  Spacer(),
                  Icon(Icons.chevron_right,
                      size: 14, color: _WidgetsTabState.primary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
