import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/i18n/l10n.dart';
import '../../../widgets/db/db.dart';

class MockExamResultScreen extends StatelessWidget {
  const MockExamResultScreen({
    super.key,
    required this.assessmentId,
    required this.result,
  });
  final String assessmentId;
  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final pct = (result['percent'] as num?)?.toInt() ?? 0;
    final score = result['score'];
    final maxScore = result['max_score'];
    final report = (result['report'] as Map?)?.cast<String, dynamic>() ?? {};
    final skillsMap = (report['skills'] as Map?)?.cast<String, dynamic>() ?? {};
    final skills = skillsMap.entries.map((e) {
      final s = (e.value as Map).cast<String, dynamic>();
      final total = (s['total'] as num?)?.toInt() ?? 0;
      final correct = (s['correct'] as num?)?.toInt() ?? 0;
      return {
        'id': e.key,
        'percent': total > 0 ? ((correct / total) * 100).round() : 0,
        'correct': correct,
        'total': total,
      };
    }).toList()
      ..sort((a, b) => (a['percent'] as int).compareTo(b['percent'] as int));

    final color = pct >= 80 ? c.primary : pct >= 60 ? c.warning : c.danger;
    final icon = pct >= 80
        ? LucideIcons.partyPopper
        : pct >= 60
            ? LucideIcons.thumbsUp
            : LucideIcons.dumbbell;

    return Scaffold(
      appBar: AppBar(title: Text(context.t('auto.exam_result'))),
      body: ListView(
        padding: const EdgeInsets.all(DbSpace.x5),
        children: [
          const SizedBox(height: DbSpace.x2),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Icon(icon, size: 32, color: color),
            ),
          ),
          const SizedBox(height: DbSpace.x3),
          Center(
              child: Text(context.t('school.examComplete'),
                  style: DbType.titleLg.copyWith(color: c.text, fontSize: 22))),
          const SizedBox(height: DbSpace.x5),
          Center(
            child: Text('$pct%',
                style: DbType.display.copyWith(fontSize: 56, color: color)),
          ),
          Center(
              child: Text(context.t('ui.correct', {'v0': (score).toString(), 'v1': (maxScore).toString()}),
                  style: DbType.body.copyWith(color: c.textMuted))),
          const SizedBox(height: DbSpace.x8),
          if (skills.isNotEmpty) ...[
            Text(context.t('ui.by_skill').toUpperCase(), style: DbType.label.copyWith(color: c.textFaint)),
            const SizedBox(height: DbSpace.x3),
            ...skills.map((s) {
              final p = s['percent'] as int;
              final barColor = p < 60 ? c.danger : p < 80 ? c.warning : c.primary;
              return Padding(
                padding: const EdgeInsets.only(bottom: DbSpace.x3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(s['id'] as String,
                              style: DbType.caption.copyWith(
                                  fontFamily: 'monospace', color: c.textFaint))),
                      Text('$p%',
                          style: DbType.body.copyWith(
                              fontWeight: FontWeight.w700, color: barColor)),
                    ]),
                    const SizedBox(height: DbSpace.x2),
                    ClipRRect(
                      borderRadius: DbRadius.rSm,
                      child: LinearProgressIndicator(
                        value: p / 100.0,
                        minHeight: 8,
                        backgroundColor: c.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation(barColor),
                      ),
                    ),
                    const SizedBox(height: DbSpace.x1),
                    Text(context.t('ui.correct', {'v0': (s['correct']).toString(), 'v1': (s['total']).toString()}),
                        style: DbType.caption.copyWith(color: c.textFaint)),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: DbSpace.x6),
          DbButton(
            label: context.t('auto.back_to_school'),
            size: DbButtonSize.lg,
            expand: true,
            onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
          ),
        ],
      ),
    );
  }
}
