import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';

class SkillDetailScreen extends StatefulWidget {
  const SkillDetailScreen({super.key, required this.skillId});
  final String skillId;
  @override
  State<SkillDetailScreen> createState() => _SkillDetailScreenState();
}

class _SkillDetailScreenState extends State<SkillDetailScreen> {
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final sp = context.read<SchoolProvider>();
    try {
      final d = await sp.skillDetail(widget.skillId, lang);
      if (mounted) setState(() => _data = d);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.t('auto.skill_detail'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _data == null
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x4),
                child: Column(
                  children: [
                    DbCourseCardSkeleton(),
                    SizedBox(height: DbSpace.x4),
                    DbListSkeleton(rows: 3, showAvatar: false),
                  ],
                ),
              )
            : _buildBody(context, c),
      ),
    );
  }

  Widget _buildBody(BuildContext context, DbColors c) {
    final skill = _data!['skill'] as Map;
    final mastery = _data!['mastery'] as Map?;
    final stats = (_data!['stats'] as Map?) ?? {};
    final lessons = (_data!['lessons'] as List?) ?? [];
    final score = mastery != null
        ? ((mastery['mastery_score'] as num?)?.toDouble() ?? 0) * 100
        : 0.0;
    final scoreColor =
        score >= 80 ? c.success : score >= 60 ? c.info : c.warning;

    return ListView(
      key: const ValueKey('loaded'),
      padding: const EdgeInsets.all(DbSpace.x4),
      children: [
        Text(
          skill['code'] ?? '',
          style: DbType.label.copyWith(color: c.textFaint, fontFamily: 'monospace'),
        ),
        const SizedBox(height: DbSpace.x1),
        Text(skill['title'] ?? '', style: DbType.heading.copyWith(color: c.text)),
        const SizedBox(height: DbSpace.x5),
        DbCard(
          padding: const EdgeInsets.all(DbSpace.x5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('school.mastery').toUpperCase(),
                  style: DbType.label.copyWith(color: c.textFaint)),
              const SizedBox(height: DbSpace.x2),
              Text('${score.round()}%', style: DbType.display.copyWith(color: c.text)),
              Text(
                context.t('ui.correct', {'v0': (stats['correct']).toString(), 'v1': (stats['attempts']).toString()}),
                style: DbType.caption.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: DbSpace.x3),
              ClipRRect(
                borderRadius: DbRadius.rPill,
                child: LinearProgressIndicator(
                  value: (score / 100).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: c.surfaceAlt,
                  valueColor: AlwaysStoppedAnimation(scoreColor),
                ),
              ),
            ],
          ),
        ),
        if (lessons.isNotEmpty) ...[
          const SizedBox(height: DbSpace.x5),
          Text(context.t('school.lessonsTeachSkill').toUpperCase(), style: DbType.label.copyWith(color: c.textFaint)),
          const SizedBox(height: DbSpace.x2),
          ...lessons.map<Widget>((l) => Padding(
                padding: const EdgeInsets.only(bottom: DbSpace.x2),
                child: DbCard(
                  child: Text(l['title'] ?? '', style: DbType.title.copyWith(color: c.text)),
                ),
              )),
        ],
      ],
    );
  }
}
