import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/i18n/l10n.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../providers/pro_provider.dart';
import '../../../screens/pro/daily_limit_screen.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../models/school_models.dart';
import '../providers/school_provider.dart';
import '../services/lesson_download_manager.dart';
import '../widgets/lesson_layout/lesson_layout_view.dart';
import '../widgets/renderers/renderer_registry.dart';
import 'lesson_reward_screen.dart';

/// Interactive block types (mirrors React's INTERACTIVE_TYPES set).
const _interactiveTypes = {
  'custom.exercise',
  'custom.trueFalse',
  'custom.matching',
  'custom.quiz',
  'custom.writing',
};

/// The single entry point for every school lesson.
///
/// Push `/school/lessons` with `{lessonId}` from anywhere. The screen loads
/// the lesson once and picks the renderer itself:
///
/// * **Layout lesson** (layout.html + layout.css): [LessonLayoutView]
/// * **Block lesson**: native block list
/// * **Legacy item lesson**: one item at a time
///
/// Saving answers, progress, finishing and the reward screen are shared, so
/// callers never need to know which kind of lesson they are opening.
class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.lessonId,
    this.mode,
    this.language,
  });

  final String lessonId;
  final String? language;

  /// 'retry' | 'review' | null
  final String? mode;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  SchoolLessonDetail? _lesson;
  bool _loading = true;
  Object? _loadError;
  bool _finishing = false;
  String? _finishError;
  int _index = 0;
  Map<String, dynamic>? _feedback;
  Map<String, dynamic>? _finishResult;

  /// Saved answers keyed by block key: { key: {'is_correct': bool, 'answer_json': Map} }
  final Map<String, Map<String, dynamic>> _answeredMap = {};

  /// Keys answered since this screen opened (drives retry mode).
  final Set<String> _answeredNow = {};

  DateTime _startedAt = DateTime.now();

  bool get _isRetryMode => widget.mode == 'retry';

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProProvider>().load();
    });
  }

  Future<void> _load() async {
    final lang =
        widget.language ?? context.read<LocaleProvider>().locale.languageCode;
    if (!kIsWeb) context.read<LessonDownloadManager>().setLanguage(lang);
    final sp = context.read<SchoolProvider>();
    try {
      final results = await Future.wait<Object>([
        sp.loadLesson(widget.lessonId, lang),
        sp.getBlockAnswers(widget.lessonId).catchError((Object error) {
          debugPrint('[school] saved answers unavailable: $error');
          return <Map<String, dynamic>>[];
        }),
      ]);
      final lesson = results[0] as SchoolLessonDetail;
      final saved = results[1] as List<Map<String, dynamic>>;
      if (!mounted) return;

      _answeredMap.clear();
      for (final a in saved) {
        final bid = a['block_id']?.toString();
        if (bid == null) continue;
        _answeredMap[bid] = {
          'is_correct': a['is_correct'] == true || a['is_correct'] == 1,
          'answer_json': a['answer_json'],
        };
      }
      setState(() {
        _lesson = lesson;
        _loadError = null;
        _loading = false;
      });
      // Keep the parent School page's remaining daily lesson count fresh.
      context.read<ProProvider>().load();
    } catch (e, st) {
      debugPrint('[LessonScreen] load failed for ${widget.lessonId}: $e\n$st');
      if (mounted) {
        setState(() {
          _loadError = e;
          _loading = false;
        });
      }
    }
  }

  void _reload() {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    _load();
  }

  String _keyOfBlock(SchoolBlock b) {
    if (b.type == 'custom.exercise') {
      return (b.props['exercise_id'] ?? b.id).toString();
    }
    return b.id;
  }

  bool _isInteractive(SchoolBlock b) => _interactiveTypes.contains(b.type);

  bool _isAnswered(String key) =>
      _isRetryMode ? _answeredNow.contains(key) : _answeredMap.containsKey(key);

  ({int answered, int total}) _progressOf(Iterable<SchoolBlock> blocks) {
    var answered = 0;
    var total = 0;
    for (final b in blocks) {
      if (!_isInteractive(b)) continue;
      total++;
      if (_isAnswered(_keyOfBlock(b))) answered++;
    }
    return (answered: answered, total: total);
  }

  Future<void> _handleBlockAnswer(
    String key, {
    required bool isCorrect,
    required Map<String, dynamic> answerJson,
  }) async {
    setState(() {
      _answeredMap[key] = {'is_correct': isCorrect, 'answer_json': answerJson};
      _answeredNow.add(key);
    });
    await _saveAnswer(key, isCorrect: isCorrect, answerJson: answerJson);
  }

  Future<void> _saveAnswer(
    String key, {
    required bool isCorrect,
    required Map<String, dynamic> answerJson,
  }) async {
    final sp = context.read<SchoolProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final isAr = context.read<LocaleProvider>().locale.languageCode == 'ar';
    try {
      await sp.saveBlockAnswer(
        widget.lessonId,
        key,
        isCorrect: isCorrect,
        answerJson: answerJson,
      );
    } catch (e) {
      debugPrint('[LessonScreen] save failed for $key: $e');
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(isAr
              ? 'لم تُحفَظ إجابتك'
              : context.t('auto.your_answer_wasnt_saved')),
          action: SnackBarAction(
            label: isAr ? 'إعادة الحفظ' : context.t('auto.save_again'),
            onPressed: () =>
                _saveAnswer(key, isCorrect: isCorrect, answerJson: answerJson),
          ),
        ),
      );
    }
  }

  Future<void> _handleItemAnswer({
    required bool isCorrect,
    required double score,
    required Map<String, dynamic> answerJson,
    int? distractorIndex,
  }) async {
    final item = _lesson!.items[_index];
    final duration = DateTime.now().difference(_startedAt).inMilliseconds;
    final sp = context.read<SchoolProvider>();
    setState(() => _feedback = {'isCorrect': isCorrect, 'score': score});
    try {
      await sp.logAttempt({
        'item_id': item.id,
        'template_code': item.templateCode,
        'is_correct': isCorrect,
        'score': score,
        'answer_json': answerJson,
        if (distractorIndex != null) 'distractor_index': distractorIndex,
        'duration_ms': duration,
        'difficulty_at_time': item.difficulty,
      });
    } catch (e) {
      debugPrint('[LessonScreen] logAttempt failed: $e');
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    final sp = context.read<SchoolProvider>();
    final isAr = context.read<LocaleProvider>().locale.languageCode == 'ar';
    setState(() {
      _finishing = true;
      _finishError = null;
    });
    try {
      final result = await sp.finishLesson(widget.lessonId);
      if (!mounted) return;
      setState(() => _finishResult = result);
    } catch (_) {
      if (!mounted) return;
      setState(() => _finishError = isAr
          ? 'تعذّر إنهاء الدرس. تحقّق من اتصالك ثم أعد المحاولة.'
          : context.t(
              'auto.couldnt_finish_the_lesson_check_your_connection_then_try_aga'));
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  Future<void> _nextItem() async {
    if (_index + 1 >= _lesson!.items.length) {
      await _finish();
      return;
    }
    setState(() {
      _index++;
      _feedback = null;
      _startedAt = DateTime.now();
    });
  }

  void _openLesson(String lessonId, {String? mode}) {
    Navigator.pushReplacementNamed(context, '/school/lessons', arguments: {
      'lessonId': lessonId,
      if (mode != null) 'mode': mode,
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final isRtl = lang == 'ar' || lang == 'ku';
    final isAr = lang == 'ar';

    if (_finishResult != null) {
      return LessonRewardScreen(
        result: _finishResult!,
        lessonTitle: _lesson?.title ?? '',
        isArabic: isAr,
        onNext: (nextId) => _openLesson(nextId),
        onReview: () => _openLesson(widget.lessonId, mode: 'review'),
        onRetryWrong: () => _openLesson(widget.lessonId, mode: 'retry'),
        onSeeMap: () => Navigator.popUntil(context, (r) => r.isFirst),
        onBackToSubjects: () => Navigator.pop(context),
      );
    }

    if (_loading) return const _LessonSkeleton();

    final lesson = _lesson;
    if (lesson == null) {
      final error = _loadError;
      if (error is ApiException && error.code == 'DAILY_LESSON_LIMIT') {
        return const DailyLimitScreen();
      }
      debugPrint('[LessonScreen] showing error state: $_loadError');
      return Scaffold(
        appBar: AppBar(),
        body: DbEmptyState(
          icon: LucideIcons.cloudOff,
          title: isAr
              ? 'تعذّر تحميل الدرس'
              : context.t('auto.couldnt_load_this_lesson'),
          body: error is ApiException && error.code == 'OFFLINE_ACCESS_EXPIRED'
              ? context.t('offline.schoolAccessExpired')
              : isAr
                  ? 'تحقّق من اتصالك ثم أعد المحاولة.'
                  : context.t('auto.check_your_connection_then_try_again'),
          actionLabel: isAr ? 'إعادة المحاولة' : context.t('common.retry'),
          onAction: _reload,
        ),
      );
    }
    if (lesson.notPublished) {
      return Scaffold(
        appBar: AppBar(title: Text(lesson.title)),
        body: DbEmptyState(
          icon: LucideIcons.hammer,
          title: isAr ? 'قريباً' : context.t('auto.coming_soon'),
        ),
      );
    }

    if (lesson.hasLayout && !kIsWeb && !_isRetryMode) {
      return _buildLayoutLesson(context, lesson, isAr, lang);
    }

    if (lesson.hasBlocks) {
      return _buildBlockLesson(context, isRtl, isAr, lang);
    }

    if (lesson.items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(lesson.title)),
        body: DbEmptyState(
          icon: LucideIcons.inbox,
          title:
              isAr ? 'لا توجد أسئلة بعد' : context.t('auto.no_questions_yet'),
        ),
      );
    }

    return _buildItemLesson(context, isRtl, isAr, lang);
  }

  PreferredSizeWidget _lessonAppBar(
    DbColors c, {
    required String title,
    required int answered,
    required int total,
    required bool isAr,
  }) {
    final progress = total == 0 ? 1.0 : answered / total;
    return AppBar(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      titleSpacing: 0,
      leading: IconButton(
        icon: Icon(LucideIcons.x, color: c.textMuted),
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        onPressed: () => Navigator.maybePop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.title.copyWith(color: c.text, fontSize: 14),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: DbRadius.rPill,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: DbMotion.base,
              curve: DbMotion.easeOut,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: c.surfaceAlt,
                valueColor: AlwaysStoppedAnimation(c.primary),
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (!kIsWeb)
          _LessonDownloadAction(lessonId: widget.lessonId, isAr: isAr),
        if (total > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(
                start: DbSpace.x3, end: DbSpace.x4),
            child: Center(
              child: Text(
                '$answered / $total',
                style: DbType.caption.copyWith(
                  color: c.textFaint,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          )
        else
          const SizedBox(width: DbSpace.x4),
      ],
    );
  }

  Widget _finishBar(DbColors c, bool isAr,
      {required bool visible, required int total}) {
    return AnimatedSize(
      duration: DbMotion.base,
      curve: DbMotion.easeOut,
      alignment: Alignment.topCenter,
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x3),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_finishError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: DbSpace.x2),
                        child: Text(
                          _finishError!,
                          style: DbType.caption.copyWith(color: c.danger),
                        ),
                      ),
                    Row(
                      children: [
                        Icon(LucideIcons.checkCircle,
                            color: c.primary, size: 20),
                        const SizedBox(width: DbSpace.x2 + 2),
                        Expanded(
                          child: Text(
                            total == 0
                                ? (isAr
                                    ? 'وصلت إلى نهاية الدرس'
                                    : context.t('auto.youve_reached_the_end'))
                                : (isAr
                                    ? 'أكملت جميع التمارين'
                                    : context.t('auto.all_exercises_done')),
                            style: DbType.title
                                .copyWith(color: c.text, fontSize: 13.5),
                          ),
                        ),
                        DbButton(
                          label: isAr
                              ? 'إنهاء الدرس'
                              : context.t('auto.finish_lesson'),
                          loading: _finishing,
                          onPressed: _finishing ? null : _finish,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLayoutLesson(
    BuildContext context,
    SchoolLessonDetail lesson,
    bool isAr,
    String lang,
  ) {
    final c = DbColors.of(context);
    final p = _progressOf(lesson.blocks);
    final canFinish = p.total == 0 || p.answered >= p.total;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: _lessonAppBar(c,
          title: lesson.title,
          answered: p.answered,
          total: p.total,
          isAr: isAr),
      body: Column(
        children: [
          Expanded(
            child: LessonLayoutView(
              key: ValueKey('layout-${widget.lessonId}'),
              lessonId: widget.lessonId,
              title: lesson.title,
              layout: lesson.layout!,
              physicsBook: lesson.physicsBook,
              blocks: lesson.blocks,
              initialAnswers: _answeredMap,
              lang: lang,
              keyOf: _keyOfBlock,
              isInteractive: _isInteractive,
              onAnswer: (a) => _handleBlockAnswer(
                a.blockKey,
                isCorrect: a.isCorrect,
                answerJson: a.answerJson,
              ),
              onOpenLesson: (id) => _openLesson(id),
            ),
          ),
          _finishBar(c, isAr, visible: canFinish, total: p.total),
        ],
      ),
    );
  }

  Widget _buildBlockLesson(
      BuildContext context, bool isRtl, bool isAr, String lang) {
    final c = DbColors.of(context);
    final allBlocks = _lesson!.blocks;

    List<SchoolBlock> blocks;
    if (_isRetryMode) {
      blocks = allBlocks.where((b) {
        if (!_isInteractive(b)) return false;
        final saved = _answeredMap[_keyOfBlock(b)];
        return saved != null && saved['is_correct'] == false;
      }).toList();

      if (blocks.isEmpty) {
        return Scaffold(
          backgroundColor: c.primarySubtle,
          body: DbEmptyState(
            icon: LucideIcons.partyPopper,
            title: isAr ? 'لا توجد أخطاء!' : context.t('auto.no_mistakes'),
            body: isAr
                ? 'أجبت على كل الأسئلة بشكل صحيح.'
                : context.t('auto.you_got_every_question_right'),
            actionLabel:
                isAr ? 'عد إلى الدرس' : context.t('auto.back_to_lesson'),
            onAction: () => _openLesson(widget.lessonId),
          ),
        );
      }
    } else {
      blocks = allBlocks;
    }

    final p = _progressOf(blocks);
    final canFinish = p.total == 0 || p.answered >= p.total;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: _lessonAppBar(c,
          title: _lesson!.title,
          answered: p.answered,
          total: p.total,
          isAr: isAr),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          children: [
            if (_isRetryMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    DbSpace.x4, DbSpace.x3, DbSpace.x4, 0),
                child: DbCard(
                  color: c.warning.withValues(alpha: 0.10),
                  borderColor: c.warning,
                  padding: const EdgeInsets.all(DbSpace.x3 + 2),
                  child: Row(
                    children: [
                      Icon(LucideIcons.refreshCw, color: c.warning, size: 18),
                      const SizedBox(width: DbSpace.x2 + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr
                                  ? 'وضع المراجعة'
                                  : context.t('auto.review_mode'),
                              style: DbType.title
                                  .copyWith(color: c.text, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isAr
                                  ? 'أعد المحاولة على ${blocks.length} سؤال'
                                  : context.t('ui.retry_question_you_got_wrong',
                                      {'v0': (blocks.length).toString()}),
                              style:
                                  DbType.caption.copyWith(color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openLesson(widget.lessonId),
                        child:
                            Text(isAr ? 'إلغاء' : context.t('common.cancel')),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(DbSpace.x4),
                itemCount: blocks.length,
                itemBuilder: (context, i) {
                  final b = blocks[i];
                  final key = _keyOfBlock(b);
                  final isInteractive = _isInteractive(b);
                  final locked = _isAnswered(key);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: DbSpace.x4),
                    child: DbCard(
                      padding: const EdgeInsets.all(DbSpace.x5),
                      child: buildRenderer(
                        templateCode: b.type,
                        payload: b.props,
                        lang: lang,
                        locked: locked,
                        onAnswer: ({
                          required bool isCorrect,
                          required double score,
                          required Map<String, dynamic> answerJson,
                          int? distractorIndex,
                        }) {
                          if (!isInteractive) return;
                          _handleBlockAnswer(key,
                              isCorrect: isCorrect, answerJson: answerJson);
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            _finishBar(c, isAr, visible: canFinish, total: p.total),
          ],
        ),
      ),
    );
  }

  Widget _buildItemLesson(
      BuildContext context, bool isRtl, bool isAr, String lang) {
    final item = _lesson!.items[_index];
    final isLast = _index == _lesson!.items.length - 1;
    final pct = (_index + (_feedback != null ? 1 : 0)) / _lesson!.items.length;

    final c = DbColors.of(context);
    final correct = _feedback?['isCorrect'] == true;
    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: ClipRRect(
          borderRadius: DbRadius.rSm,
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: c.surfaceAlt,
            valueColor: AlwaysStoppedAnimation(c.primary),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: DbSpace.x3),
            child: Center(
              child: Text('${_index + 1} / ${_lesson!.items.length}',
                  style: DbType.caption.copyWith(
                      color: c.textFaint, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x4, DbSpace.x4, DbSpace.x4, DbSpace.x2),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(_lesson!.title,
                    style: DbType.label.copyWith(color: c.textFaint)),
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
                    onAnswer: _handleItemAnswer,
                    locked: _feedback != null,
                  ),
                ),
              ),
            ),
            if (_feedback != null)
              Container(
                padding: const EdgeInsets.all(DbSpace.x4),
                decoration: BoxDecoration(
                  color: correct
                      ? c.primarySubtle
                      : c.danger.withValues(alpha: 0.10),
                  border: Border(
                    top: BorderSide(
                      color: correct ? c.primary : c.danger,
                      width: 2,
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Icon(
                        correct
                            ? LucideIcons.checkCircle
                            : LucideIcons.alertCircle,
                        color: correct ? c.primary : c.danger,
                      ),
                      const SizedBox(width: DbSpace.x2),
                      Expanded(
                        child: Text(
                          correct
                              ? (isAr
                                  ? 'إجابة صحيحة'
                                  : context.t('lesson.correctCount'))
                              : (isAr
                                  ? 'ليست صحيحة'
                                  : context.t('lesson.wrong')),
                          style: DbType.titleLg.copyWith(
                            color: correct ? c.primary : c.danger,
                          ),
                        ),
                      ),
                      DbButton(
                        label: isLast
                            ? (isAr ? 'إنهاء' : context.t('learn.finish'))
                            : (isAr ? 'متابعة' : context.t('common.continue')),
                        variant: correct
                            ? DbButtonVariant.primary
                            : DbButtonVariant.danger,
                        loading: isLast && _finishing,
                        onPressed: _nextItem,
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
}

/// Per-lesson offline-download control shown in the lesson app bar —
/// mirrors the trailing icon on the lesson tile in [SubjectHomeScreen].
class _LessonDownloadAction extends StatelessWidget {
  const _LessonDownloadAction({required this.lessonId, required this.isAr});
  final String lessonId;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final mgr = context.watch<LessonDownloadManager>();
    final progress = mgr.progressOf(lessonId);
    final pro = context.watch<ProProvider>().isPro;
    final role = context.read<AuthProvider>().user?.role;
    final canDownload =
        pro || const {'admin', 'developer', 'teacher'}.contains(role);
    void startOrUpgrade() {
      if (canDownload) {
        mgr.enqueueLesson(lessonId);
      } else {
        Navigator.pushNamed(context, '/pro');
      }
    }

    switch (progress.status) {
      case LessonDlStatus.queued:
      case LessonDlStatus.downloading:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: DbSpace.x2),
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                value: progress.status == LessonDlStatus.downloading &&
                        progress.percent > 0
                    ? progress.percent
                    : null,
                color: c.primary,
              ),
            ),
          ),
        );
      case LessonDlStatus.complete:
        return IconButton(
          icon: Icon(LucideIcons.cloudCheck, color: c.success),
          tooltip: isAr ? 'تم التنزيل' : context.t('auto.downloaded'),
          onPressed: null,
        );
      case LessonDlStatus.unsupported:
        return IconButton(
          icon: Icon(LucideIcons.cloudOff, color: c.warning),
          tooltip: isAr
              ? 'يتطلب اتصالاً بالإنترنت'
              : context.t('auto.requires_internet'),
          onPressed: null,
        );
      case LessonDlStatus.failed:
        return IconButton(
          icon: Icon(LucideIcons.refreshCw, color: c.danger),
          tooltip: isAr ? 'إعادة المحاولة' : context.t('auto.retry_download'),
          onPressed: canDownload
              ? () => mgr.retryDownload(lessonId)
              : () => Navigator.pushNamed(context, '/pro'),
        );
      case LessonDlStatus.none:
        return IconButton(
          icon: Icon(
              canDownload ? LucideIcons.cloudDownload : LucideIcons.lockKeyhole,
              color: canDownload ? c.textMuted : c.primary),
          tooltip: canDownload
              ? (isAr
                  ? 'تنزيل للاستخدام دون اتصال'
                  : context.t('auto.download_for_offline'))
              : (isAr
                  ? 'تنزيل الدرس متاح لمشتركي برو'
                  : 'Go Pro to download offline'),
          onPressed: startOrUpgrade,
        );
    }
  }
}

class _LessonSkeleton extends StatelessWidget {
  const _LessonSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.x, color: c.textMuted),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const DbSkeletonBox(width: 160, height: 10),
      ),
      body: const DbLessonShimmer(showHeader: false),
    );
  }
}
