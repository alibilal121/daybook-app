import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

class LedgerTab extends StatefulWidget {
  const LedgerTab({super.key});
  @override
  State<LedgerTab> createState() => _LedgerTabState();
}

class _LedgerTabState extends State<LedgerTab> {
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const surface = Color(0xFFFFFFFF);
  static const paper = Color(0xFFFAFAFA);
  static const primary = Color(0xFF059669);

  bool _loading = true;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/learning/profile/stats');
      if (!mounted) return;
      setState(() {
        _stats = r.data is Map ? Map<String, dynamic>.from(r.data as Map) : {};
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  int _i(String k) => (_stats[k] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return GridView.count(
        crossAxisCount: MediaQuery.of(context).size.width >= 720 ? 4 : 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.4,
        padding: const EdgeInsets.all(16),
        children: List.generate(
            8,
            (_) => Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: line),
                  ),
                )),
      );
    }

    final league = _stats['league'];
    final leagueName = league is Map ? league['name']?.toString() : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Big stats row ──
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 720 ? 4 : 2;
          return GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.15,
            children: [
              _BigStat(
                icon: Icons.star,
                iconColor: const Color(0xFFF59E0B),
                label: 'TOTAL XP',
                value: _thousands(_i('totalXp')),
              ),
              _BigStat(
                icon: Icons.local_fire_department,
                iconColor: const Color(0xFFF97316),
                label: 'CURRENT STREAK',
                value: '${_i('streak')} ${_i('streak') == 1 ? "day" : "days"}',
              ),
              _BigStat(
                icon: Icons.emoji_events,
                iconColor: const Color(0xFFD97706),
                label: 'LONGEST STREAK',
                value: '${_i('longestStreak')}',
              ),
              _BigStat(
                icon: Icons.gps_fixed,
                iconColor: primary,
                label: 'ACTIVE DAYS',
                value: '${_i('activeDays')}',
              ),
            ],
          );
        }),
        const SizedBox(height: 16),

        // ── Breakdown card ──
        Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Text(
                  'Activity breakdown',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: ink,
                  ),
                ),
              ),
              Container(height: 1, color: line),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _Row(
                      icon: Icons.school_outlined,
                      iconColor: primary,
                      label: 'Lessons completed',
                      value: _i('lessonsCompleted'),
                    ),
                    const SizedBox(height: 14),
                    _Row(
                      icon: Icons.menu_book_outlined,
                      iconColor: primary,
                      label: 'Units completed',
                      value: _i('unitsCompleted'),
                    ),
                    const SizedBox(height: 14),
                    _Row(
                      icon: Icons.star,
                      iconColor: const Color(0xFFF59E0B),
                      label: 'Words learned',
                      value: _i('wordsLearned'),
                    ),
                    const SizedBox(height: 14),
                    _Row(
                      icon: Icons.emoji_events,
                      iconColor: const Color(0xFFD97706),
                      label: 'Achievements unlocked',
                      value: _i('achievementsUnlocked'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── League banner ──
        if (leagueName != null && leagueName.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, size: 28, color: Colors.white),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CURRENT LEAGUE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      leagueName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String _thousands(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

class _BigStat extends StatelessWidget {
  const _BigStat({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _LedgerTabState.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _LedgerTabState.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFF4F4F5),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: _LedgerTabState.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w600,
              color: Color(0xFFA1A1AA),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF52525B)),
          ),
        ),
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: _LedgerTabState.ink,
          ),
        ),
      ],
    );
  }
}
