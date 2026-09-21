import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
    final c = DbColors.of(context);
    Widget body;
    if (_loading) {
      body = const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.all(DbSpace.x5),
        child: DbListSkeleton(rows: 6),
      );
    } else if (_rows.isEmpty) {
      body = DbEmptyState(
        key: const ValueKey('empty'),
        icon: LucideIcons.trophy,
        title: 'No scores yet',
        body: 'Play a round of Match Madness to appear here.',
      );
    } else {
      body = RefreshIndicator(
        key: const ValueKey('loaded'),
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
          itemCount: _rows.length,
          separatorBuilder: (_, __) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
            child: Divider(height: 1, color: c.border),
          ),
          itemBuilder: (context, i) {
            final r = _rows[i];
            final rank = r['rank'] ?? (i + 1);
            final name = (r['username'] ?? 'Player').toString();
            final score = (r['score'] ?? 0).toString();
            final top3 = rank <= 3;
            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DbSpace.x5, vertical: DbSpace.x3,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: top3
                        ? c.warning.withValues(alpha: 0.15)
                        : c.surfaceAlt,
                    child: Text(
                      '$rank',
                      style: DbType.title.copyWith(
                        color: top3 ? c.warning : c.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: DbSpace.x3),
                  Expanded(
                    child: Text(name, style: DbType.title.copyWith(color: c.text)),
                  ),
                  Text(score, style: DbType.title.copyWith(color: c.text)),
                ],
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Match madness leaderboard')),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: body,
      ),
    );
  }
}
