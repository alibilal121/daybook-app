import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

/// Roleplay scenarios list — mirrors React pages/practice/RoleplayList.jsx.
class RoleplayListScreen extends StatefulWidget {
  const RoleplayListScreen({super.key});
  @override
  State<RoleplayListScreen> createState() => _RoleplayListScreenState();
}

class _RoleplayListScreenState extends State<RoleplayListScreen> {
  static const paper = Color(0xFFFAFAFA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const primary = Color(0xFF059669);
  static const primaryBg = Color(0xFFECFDF5);
  static const primaryInk = Color(0xFF064E3B);

  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/practice/roleplay/scenarios');
      final raw = r.data;
      List<Map<String, dynamic>> list = const [];
      if (raw is List) {
        list = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else if (raw is Map) {
        for (final k in const ['scenarios', 'items', 'data']) {
          final v = raw[k];
          if (v is List) {
            list = v
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
            break;
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        titleSpacing: 0,
        title: const Text(
          'Roleplay',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: ink,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: _HairLine(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              color: primary,
              child: _items.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 80),
                        _EmptyState(),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (ctx, i) =>
                          _ScenarioCard(item: _items[i], palette: null),
                    ),
            ),
    );
  }
}

class _HairLine extends StatelessWidget {
  const _HairLine();
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: _RoleplayListScreenState.line);
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          const Text('🎭', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          const Text(
            'No scenarios yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _RoleplayListScreenState.ink,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Roleplay scenarios will appear here once they are added.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: _RoleplayListScreenState.slate,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScenarioCard extends StatelessWidget {
  const _ScenarioCard({required this.item, required this.palette});
  final Map<String, dynamic> item;
  final dynamic palette;

  @override
  Widget build(BuildContext context) {
    const surface = _RoleplayListScreenState.surface;
    const line = _RoleplayListScreenState.line;
    const ink = _RoleplayListScreenState.ink;
    const slate = _RoleplayListScreenState.slate;
    const primaryBg = _RoleplayListScreenState.primaryBg;
    const primaryInk = _RoleplayListScreenState.primaryInk;

    final id = item['id'] ?? item['scenarioId'] ?? item['scenario_id'];
    final title = (item['title'] ?? item['name'] ?? 'Scenario').toString();
    final desc = (item['description'] ?? item['desc'] ?? '').toString();
    final difficulty = (item['difficulty'] ?? item['level'] ?? '').toString();
    final emoji = (item['emoji'] ?? item['icon'] ?? '🎭').toString();
    final minutes = item['duration'] ?? item['durationMinutes'];

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: id == null
            ? null
            : () => Navigator.pushNamed(
                  context,
                  '/practice/roleplay/chat',
                  arguments: {
                    'scenarioId': id,
                    'title': title,
                    'characterName': item['characterName'],
                    'characterAvatar': item['characterAvatar'],
                    'settingDescription': item['settingDescription'],
                  },
                ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: primaryBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: ink,
                          ),
                        ),
                        if (difficulty.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: primaryBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              difficulty.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: primaryInk,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: slate),
                ],
              ),
              if (desc.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: slate,
                  ),
                ),
              ],
              if (minutes != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 14, color: slate),
                    const SizedBox(width: 4),
                    Text(
                      '$minutes min',
                      style: const TextStyle(fontSize: 12, color: slate),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
