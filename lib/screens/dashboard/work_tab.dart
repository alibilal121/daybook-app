import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

class WorkTab extends StatefulWidget {
  const WorkTab({super.key});
  @override
  State<WorkTab> createState() => _WorkTabState();
}

class _WorkTabState extends State<WorkTab> {
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const surface = Color(0xFFFFFFFF);
  static const primary = Color(0xFF059669);
  static const why =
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
          ? Map<String, dynamic>.from(settingsRaw as Map)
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
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Why card ──
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.auto_awesome, size: 16, color: Colors.white70),
                  SizedBox(width: 8),
                  Text(
                    'WHY I AM HERE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                why,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Log a win ──
        _Card(
          icon: Icons.auto_awesome,
          iconColor: const Color(0xFFF59E0B),
          title: 'Log a small win',
          subtitle: 'Small moments add up',
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newWinCtrl,
                  decoration: InputDecoration(
                    hintText: 'What went well today?',
                    filled: true,
                    fillColor: surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: line),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 48,
                height: 46,
                child: FilledButton(
                  onPressed: _addWin,
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Icon(Icons.add, size: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Tomorrow's priority ──
        _Card(
          icon: Icons.gps_fixed,
          iconColor: primary,
          title: "Tomorrow's one priority",
          subtitle: 'Focus on what matters most',
          child: Column(
            children: [
              TextField(
                controller: _tomorrowCtrl,
                decoration: InputDecoration(
                  hintText: 'What matters tomorrow?',
                  filled: true,
                  fillColor: surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: line),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: _saving ? null : _savePriority,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF3F3F46),
                    side: const BorderSide(color: line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(_saving ? 'Saving...' : 'Save priority'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Recent wins ──
        Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  children: [
                    const Text(
                      'Recent wins',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: ink,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_wins.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFA1A1AA),
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: line),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_wins.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                  child: Column(
                    children: [
                      Text('✨', style: TextStyle(fontSize: 30)),
                      SizedBox(height: 8),
                      Text(
                        'No wins logged yet',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: slate,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Add your first one above',
                        style: TextStyle(fontSize: 11.5, color: slate),
                      ),
                    ],
                  ),
                )
              else
                for (var i = 0; i < _wins.length && i < 10; i++) ...[
                  if (i > 0) Container(height: 1, color: line),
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _WorkTabState.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _WorkTabState.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: _WorkTabState.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: _WorkTabState.slate,
            ),
          ),
          const SizedBox(height: 12),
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
    final text = (win['text'] ?? win['body'] ?? '').toString();
    final createdAt = win['created_at']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text(
              '✓',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _WorkTabState.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF27272A),
                  ),
                ),
                if (createdAt != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    _shortDate(createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFA1A1AA),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 16),
            color: const Color(0xFFD4D4D8),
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
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${m[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}
