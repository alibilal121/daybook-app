import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/i18n/l10n.dart';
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
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = false; });
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final rows = await context.read<SchoolProvider>().loadMastery(lang);
      if (mounted) setState(() { _rows = rows; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = true; });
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
    } else if (_error) {
      body = DbEmptyState(
        key: const ValueKey('error'),
        icon: LucideIcons.cloudOff,
        title: context.t('auto.couldnt_load_mastery_data'),
        body: context.t('auto.check_your_connection_and_try_again'),
        actionLabel: context.t('common.retry'),
        onAction: _load,
      );
    } else if (_rows == null || _rows!.isEmpty) {
      body = DbEmptyState(
        key: ValueKey('empty'),
        icon: LucideIcons.barChart,
        title: context.t('auto.no_mastery_data_yet'),
        body: context.t('auto.complete_a_lesson_to_start_tracking_mastery'),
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
                      context.t('ui.attempts', {'v0': ((m.score * 100).round()).toString(), 'v1': (m.evidence).toString()}),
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
      appBar: AppBar(title: Text(context.t('auto.my_mastery'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: body,
      ),
    );
  }
}
