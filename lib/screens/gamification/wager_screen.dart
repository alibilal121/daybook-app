import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/extra_api.dart';

class WagerScreen extends StatefulWidget {
  const WagerScreen({super.key});
  @override
  State<WagerScreen> createState() => _WagerScreenState();
}

class _WagerScreenState extends State<WagerScreen> {
  Map<String, dynamic>? _today;
  bool _loading = true;
  bool _placing = false;
  int _xp = 20;
  int _lessons = 3;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = context.read<ExtraApi>();
    final r = await api.wagerToday();
    if (mounted) {
      setState(() {
        _today = r;
        _loading = false;
      });
    }
  }

  Future<void> _place() async {
    setState(() => _placing = true);
    final api = context.read<ExtraApi>();
    final ok = await api.placeWager(xp: _xp, lessonsTarget: _lessons);
    if (mounted) {
      setState(() => _placing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Wager placed' : 'Failed to place wager')),
      );
      if (ok) _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daily wager')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_today != null && _today!['active'] == true)
                  Card(
                    color: Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Wager active',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(
                              'Target: ${_today!['lessons_target'] ?? '-'} lessons'),
                          Text('Stake: ${_today!['xp'] ?? '-'} XP'),
                          const SizedBox(height: 8),
                          Text(
                            'Complete your target today to double your stake.',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Place today\'s wager',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          const Text(
                            'Bet XP on yourself. Complete the target, win double. Miss it, lose the stake.',
                            style: TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 20),
                          Text('Stake: $_xp XP'),
                          Slider(
                            min: 10,
                            max: 100,
                            divisions: 9,
                            value: _xp.toDouble(),
                            label: '$_xp',
                            onChanged: (v) => setState(() => _xp = v.round()),
                          ),
                          const SizedBox(height: 12),
                          Text('Target: $_lessons lessons'),
                          Slider(
                            min: 1,
                            max: 10,
                            divisions: 9,
                            value: _lessons.toDouble(),
                            label: '$_lessons',
                            onChanged: (v) =>
                                setState(() => _lessons = v.round()),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              icon: const Icon(Icons.local_fire_department),
                              label: Text(_placing
                                  ? 'Placing...'
                                  : 'Place wager ($_xp XP)'),
                              onPressed: _placing ? null : _place,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
