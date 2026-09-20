import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/extra_api.dart';

class MatchLeaderboardScreen extends StatefulWidget {
  const MatchLeaderboardScreen({super.key});
  @override
  State<MatchLeaderboardScreen> createState() => _MatchLeaderboardScreenState();
}

class _MatchLeaderboardScreenState extends State<MatchLeaderboardScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r = await context.read<ExtraApi>().matchMadnessLeaderboard();
    if (mounted) {
      setState(() {
        _rows = r;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Match madness leaderboard')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
          : RefreshIndicator(
              onRefresh: _load,
              child: _rows.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 200),
                        Center(child: Text('No scores yet')),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _rows.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final r = _rows[i];
                        final rank = r['rank'] ?? (i + 1);
                        final name = (r['username'] ?? 'Player').toString();
                        final score = (r['score'] ?? 0).toString();
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: rank <= 3
                                ? Colors.amber.shade100
                                : Colors.grey.shade200,
                            child: Text('$rank',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: rank <= 3
                                      ? Colors.orange.shade900
                                      : Colors.grey.shade700,
                                )),
                          ),
                          title: Text(name),
                          trailing: Text(score,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              )),
                        );
                      },
                    ),
            ),
    );
  }
}
