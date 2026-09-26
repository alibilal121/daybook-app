import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';
import '../widgets/renderers/renderer_registry.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, this.embedded = false});

  /// Inside the Review hub: the hub supplies the app bar.
  final bool embedded;
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<SchoolReviewItem>? _rows;
  bool _loading = true;
  bool _error = false;

  // Session state
  List<SchoolItem>? _items;
  int _index = 0;
  Map<String, dynamic>? _feedback;
  DateTime _startedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = false; });
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final rows = await context.read<SchoolProvider>().loadReviewDue(lang);
      if (mounted) setState(() { _rows = rows; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = true; });
    }
  }

  Future<void> _startSkill(String skillId) async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    List<SchoolItem> items;
    try {
      items = await context.read<SchoolProvider>().loadNextItems(skillId, lang, limit: 5);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.could_not_start_review_check_your_connection'))),
      );
      return;
    }
    if (!mounted) return;
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.no_items_available_for_this_skill_yet'))),
      );
      return;
    }
    setState(() {
      _items = items;
      _index = 0;
      _feedback = null;
      _startedAt = DateTime.now();
    });
  }

  Future<void> _handleAnswer({
    required bool isCorrect, required double score,
    required Map<String, dynamic> answerJson, int? distractorIndex,
  }) async {
    final item = _items![_index];
    final duration = DateTime.now().difference(_startedAt).inMilliseconds;
    setState(() => _feedback = {'isCorrect': isCorrect, 'score': score});
    try {
      await context.read<SchoolProvider>().logAttempt({
        'item_id': item.id,
        'template_code': item.templateCode,
        'is_correct': isCorrect,
        'score': score,
        'answer_json': answerJson,
        'duration_ms': duration,
        'difficulty_at_time': item.difficulty,
      });
    } catch (_) {}
  }

  Future<void> _next() async {
    if (_index + 1 >= _items!.length) {
      setState(() { _items = null; _feedback = null; });
      await _load();
      return;
    }
    setState(() { _index++; _feedback = null; _startedAt = DateTime.now(); });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final isRtl = lang == 'ar' || lang == 'ku';

    // ── Active session ──
    if (_items != null) {
      final item = _items![_index];
      final isLast = _index == _items!.length - 1;
      final pct = ((_index + (_feedback != null ? 1 : 0)) / _items!.length);
      final isCorrect = _feedback?['isCorrect'] == true;

      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(LucideIcons.x),
            onPressed: () => setState(() { _items = null; _feedback = null; }),
          ),
          title: ClipRRect(
            borderRadius: DbRadius.rPill,
            child: LinearProgressIndicator(
              value: pct, minHeight: 8,
              backgroundColor: c.surfaceAlt,
              valueColor: AlwaysStoppedAnimation(c.info),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: DbSpace.x3),
              child: Center(
                child: Text(
                  '${_index + 1} / ${_items!.length}',
                  style: DbType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        body: Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x2),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(context.t('nav.review').toUpperCase(), style: DbType.label.copyWith(color: c.info)),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(DbSpace.x4),
                  child: DbCard(
                    padding: const EdgeInsets.all(DbSpace.x5),
                    child: buildRenderer(
                      templateCode: item.templateCode,
                      payload: item.payload,
                      lang: lang,
                      onAnswer: _handleAnswer,
                      locked: _feedback != null,
                    ),
                  ),
                ),
              ),
              if (_feedback != null)
                Container(
                  padding: const EdgeInsets.all(DbSpace.x4),
                  decoration: BoxDecoration(
                    color: (isCorrect ? c.success : c.danger).withValues(alpha: 0.1),
                    border: Border(top: BorderSide(color: isCorrect ? c.success : c.danger, width: 2)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isCorrect ? context.t('lesson.correct') : context.t('lesson.wrong'),
                            style: DbType.titleLg.copyWith(
                              color: isCorrect ? c.success : c.danger,
                            ),
                          ),
                        ),
                        DbButton(
                          label: isLast ? context.t('common.done') : context.t('common.continue'),
                          variant: isCorrect ? DbButtonVariant.primary : DbButtonVariant.danger,
                          onPressed: _next,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // ── Due list ──
    Widget body;
    if (_loading) {
      body = const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.all(DbSpace.x4),
        child: DbListSkeleton(rows: 5, showAvatar: false),
      );
    } else if (_error) {
      body = DbEmptyState(
        key: const ValueKey('error'),
        icon: LucideIcons.cloudOff,
        title: context.t('auto.couldnt_load_your_review_queue'),
        body: context.t('auto.check_your_connection_and_try_again'),
        actionLabel: context.t('common.retry'),
        onAction: _load,
      );
    } else if (_rows == null || _rows!.isEmpty) {
      body = DbEmptyState(
        key: const ValueKey('empty'),
        icon: LucideIcons.partyPopper,
        title: context.t('school.nothingDue'),
        body: context.t('auto.master_more_skills_and_theyll_start_appearing_here'),
      );
    } else {
      body = ListView.separated(
        key: const ValueKey('loaded'),
        padding: const EdgeInsets.all(DbSpace.x4),
        itemCount: _rows!.length,
        separatorBuilder: (_, __) => const SizedBox(height: DbSpace.x2),
        itemBuilder: (_, i) {
          final r = _rows![i];
          return DbCard(
            padding: EdgeInsets.zero,
            onTap: () => _startSkill(r.skillId),
            child: DbListRow(
              title: r.title,
              subtitle: '${r.intervalDays}d interval · ${(r.masteryScore * 100).round()}% mastery',
              leadingIcon: LucideIcons.calendarClock,
              trailing: Icon(LucideIcons.play, color: c.textMuted),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: Text(context.t('auto.review_queue'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: body,
      ),
    );
  }
}
