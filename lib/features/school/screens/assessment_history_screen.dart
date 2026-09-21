import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';

class AssessmentHistoryScreen extends StatefulWidget {
  const AssessmentHistoryScreen({super.key});
  @override
  State<AssessmentHistoryScreen> createState() => _AssessmentHistoryScreenState();
}

class _AssessmentHistoryScreenState extends State<AssessmentHistoryScreen> {
  List<Map<String, dynamic>>? _rows;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sp = context.read<SchoolProvider>();
    try {
      final rows = await sp.myAssessmentHistory(limit: 30);
      if (mounted) setState(() => _rows = rows);
    } catch (_) {
      if (mounted) setState(() => _rows = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    Widget body;
    if (_rows == null) {
      body = const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.all(DbSpace.x4),
        child: DbListSkeleton(rows: 5, showAvatar: false),
      );
    } else if (_rows!.isEmpty) {
      body = const DbEmptyState(
        key: ValueKey('empty'),
        icon: LucideIcons.clipboardList,
        title: 'No exams taken yet',
        body: 'Go to Mock Exams to start.',
      );
    } else {
      body = ListView.separated(
        key: const ValueKey('loaded'),
        padding: const EdgeInsets.all(DbSpace.x4),
        itemCount: _rows!.length,
        separatorBuilder: (_, __) => const SizedBox(height: DbSpace.x3),
        itemBuilder: (_, i) {
          final r = _rows![i];
          final pct = (r['percent'] as num?)?.toInt() ?? 0;
          final color = pct >= 80 ? c.primary : pct >= 60 ? c.warning : c.danger;
          return DbCard(
            padding: const EdgeInsets.all(DbSpace.x4),
            child: Row(children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: DbRadius.rLg,
                ),
                alignment: Alignment.center,
                child: Text('$pct%',
                    style: DbType.title.copyWith(color: color, fontSize: 16)),
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r['title'] ?? r['assessment_code'] ?? '',
                        style: DbType.title.copyWith(color: c.text),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: DbSpace.x1),
                    Text('${r['score']} / ${r['max_score']} correct',
                        style: DbType.caption.copyWith(color: c.textMuted)),
                  ],
                ),
              ),
            ]),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Exam history')),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: body,
      ),
    );
  }
}
