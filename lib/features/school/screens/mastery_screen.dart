import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';

class MasteryScreen extends StatefulWidget {
  const MasteryScreen({super.key});
  @override
  State<MasteryScreen> createState() => _MasteryScreenState();
}

class _MasteryScreenState extends State<MasteryScreen> {
  List<SchoolMastery>? _rows;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final rows = await context.read<SchoolProvider>().loadMastery(lang);
      if (mounted) setState(() { _rows = rows; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _stateColor(DbColors c, String s) {
    switch (s) {
      case 'mastered': return c.success;
      case 'practiced': return c.info;
      case 'learning': return c.warning;
      case 'needs_review': return c.danger;
      default: return c.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    Widget body;
    if (_loading) {
      body = const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.all(DbSpace.x4),
        child: DbListSkeleton(rows: 6, showAvatar: false),
      );
    } else if (_rows == null || _rows!.isEmpty) {
      body = const DbEmptyState(
        key: ValueKey('empty'),
        icon: LucideIcons.barChart,
        title: 'No mastery data yet',
        body: 'Complete a lesson to start tracking mastery.',
      );
    } else {
      body = ListView.separated(
        key: const ValueKey('loaded'),
        padding: const EdgeInsets.all(DbSpace.x4),
        itemCount: _rows!.length,
        separatorBuilder: (_, __) => const SizedBox(height: DbSpace.x2),
        itemBuilder: (_, i) {
          final m = _rows![i];
          final stateColor = _stateColor(c, m.state);
          return DbCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.title, style: DbType.title.copyWith(color: c.text)),
                const SizedBox(height: DbSpace.x2),
                Row(
                  children: [
                    DbPill(label: m.state.replaceAll('_', ' '), color: stateColor),
                    const Spacer(),
                    Text(
                      '${(m.score * 100).round()}% · ${m.evidence} attempts',
                      style: DbType.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My mastery')),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: body,
      ),
    );
  }
}
