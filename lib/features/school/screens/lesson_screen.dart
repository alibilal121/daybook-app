import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';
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

class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.lessonId,
    this.mode,
  });

  final String lessonId;
  /// 'retry' | 'review' | null
  final String? mode;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  SchoolLessonDetail? _lesson;
  bool _loading = true;
  bool _finishing = false;
  String? _finishError;
  int _index = 0;
  Map<String, dynamic>? _feedback;
  Map<String, dynamic>? _finishResult;

  /// Saved answers keyed by block id: { blockId: {'is_correct': bool, 'answer_json': Map} }
  final Map<String, Map<String, dynamic>> _answeredMap = {};

  DateTime _startedAt = DateTime.now();

  bool get _isRetryMode => widget.mode == 'retry';
  bool get _isReviewMode => widget.mode == 'review';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final sp = context.read<SchoolProvider>();
      final lesson = await sp.loadLesson(widget.lessonId, lang);
      final saved = await sp.getBlockAnswers(widget.lessonId);
      if (!mounted) return;
      for (final a in saved) {
        final bid = a['block_id']?.toString();
        if (bid == null) continue;
        _answeredMap[bid] = {
          'is_correct': a['is_correct'] == true,
          'answer_json': a['answer_json'],
        };
      }
      setState(() {
        _lesson = lesson;
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('[LessonScreen] LOAD FAILED: $e');
      debugPrint('[LessonScreen] lessonId=${widget.lessonId} lang=$lang');
      debugPrint('[LessonScreen] stack: $st');
      if (mounted) setState(() => _loading = false);
    }
  }

  String _keyOfBlock(SchoolBlock b) {
    if (b.type == 'custom.exercise') {
      return (b.props['exercise_id'] ?? b.id).toString();
    }
    return b.id;
  }

  Future<void> _handleBlockAnswer(String blockId, Map<String, dynamic> ans) async {
    setState(() {
      _answeredMap[blockId] = {
        'is_correct': ans['isCorrect'] == true,
        'answer_json': ans['answerJson'],
      };
    });
    try {
      await context.read<SchoolProvider>().saveBlockAnswer(
        widget.lessonId,
        blockId,
        isCorrect: ans['isCorrect'] == true,
        answerJson: Map<String, dynamic>.from((ans['answerJson'] as Map?) ?? {}),
      );
    } catch (_) {}
  }

  Future<void> _handleItemAnswer({
    required bool isCorrect,
    required double score,
    required Map<String, dynamic> answerJson,
    int? distractorIndex,
  }) async {
    final item = _lesson!.items[_index];
    final duration = DateTime.now().difference(_startedAt).inMilliseconds;
    setState(() => _feedback = {'isCorrect': isCorrect, 'score': score});
    try {
      await context.read<SchoolProvider>().logAttempt({
        'item_id': item.id,
        'template_code': item.templateCode,
        'is_correct': isCorrect,
        'score': score,
        'answer_json': answerJson,
        if (distractorIndex != null) 'distractor_index': distractorIndex,
        'duration_ms': duration,
        'difficulty_at_time': item.difficulty,
      });
    } catch (_) {}
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() {
      _finishing = true;
      _finishError = null;
    });
    try {
      final result = await context.read<SchoolProvider>().finishLesson(widget.lessonId);
      if (!mounted) return;
      setState(() => _finishResult = result);
    } catch (_) {
      if (!mounted) return;
      final isAr = context.read<LocaleProvider>().locale.languageCode == 'ar';
      setState(() => _finishError = isAr
          ? 'تعذّر إنهاء الدرس. تحقّق من اتصالك.'
          : 'Couldn\'t finish the lesson. Check your connection.');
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
        onNext: (nextId) {
          Navigator.pushReplacementNamed(context, '/school/lessons',
              arguments: {'lessonId': nextId});
        },
        onReview: () {
          Navigator.pushReplacementNamed(context, '/school/lessons',
              arguments: {'lessonId': widget.lessonId, 'mode': 'review'});
        },
        onRetryWrong: () {
          Navigator.pushReplacementNamed(context, '/school/lessons',
              arguments: {'lessonId': widget.lessonId, 'mode': 'retry'});
        },
        onSeeMap: () => Navigator.popUntil(context, (r) => r.isFirst),
        onBackToSubjects: () => Navigator.pop(context),
      );
    }

    if (_loading) {
      return const Scaffold(body: _LessonSkeleton());
    }
    if (_lesson == null) {
      return Scaffold(
        appBar: AppBar(),
        body: DbEmptyState(
          icon: LucideIcons.alertCircle,
          title: isAr ? 'لم يتم العثور على الدرس' : 'Lesson not found',
          actionLabel: isAr ? 'رجوع' : 'Back',
          onAction: () => Navigator.pop(context),
        ),
      );
    }
    if (_lesson!.notPublished) {
      return Scaffold(
        appBar: AppBar(title: Text(_lesson!.title)),
        body: DbEmptyState(
          icon: LucideIcons.hammer,
          title: isAr ? 'قريباً' : 'Coming soon',
        ),
      );
    }

    // Block-based lesson (React parity)
    if (_lesson!.hasBlocks) {
      return _buildBlockLesson(context, isRtl, isAr, lang);
    }

    // Legacy item-by-item lesson
    if (_lesson!.items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(_lesson!.title)),
        body: DbEmptyState(
          icon: LucideIcons.inbox,
          title: isAr ? 'لا توجد أسئلة بعد' : 'No items yet',
        ),
      );
    }

    return _buildItemLesson(context, isRtl, isAr, lang);
  }

  // ─────────────────────────────────────────────────────────────
  //  Block-based lesson
  // ─────────────────────────────────────────────────────────────
  Widget _buildBlockLesson(
      BuildContext context, bool isRtl, bool isAr, String lang) {
    final allBlocks = _lesson!.blocks;

    // Retry: only wrong interactives
    List<SchoolBlock> blocks;
    if (_isRetryMode) {
      blocks = allBlocks.where((b) {
        if (!_interactiveTypes.contains(b.type)) return false;
        final key = _keyOfBlock(b);
        final saved = _answeredMap[key];
        return saved != null && saved['is_correct'] == false;
      }).toList();

      if (blocks.isEmpty) {
        return Builder(builder: (context) {
          final c = DbColors.of(context);
          return Scaffold(
            backgroundColor: c.primarySubtle,
            body: DbEmptyState(
              icon: LucideIcons.partyPopper,
              title: isAr ? 'لا توجد أخطاء!' : 'No mistakes!',
              body: isAr
                  ? 'أجبت على كل الأسئلة بشكل صحيح.'
                  : 'You got every question right.',
              actionLabel: isAr ? 'عد إلى الدرس' : 'Back to lesson',
              onAction: () => Navigator.pushReplacementNamed(
                  context, '/school/lessons',
                  arguments: {'lessonId': widget.lessonId}),
            ),
          );
        });
      }
    } else {
      blocks = allBlocks;
    }

    final interactiveBlocks =
        blocks.where((b) => _interactiveTypes.contains(b.type)).toList();

    int answeredCount = 0;
    for (final b in interactiveBlocks) {
      if (_answeredMap[_keyOfBlock(b)] != null) answeredCount++;
    }

    final total = interactiveBlocks.length;
    final progress = total == 0 ? 1.0 : answeredCount / total;
    final canFinish = total == 0 || answeredCount >= total;

    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.x, color: c.textMuted),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_lesson!.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.title.copyWith(color: c.text, fontSize: 13)),
            const SizedBox(height: DbSpace.x1),
            ClipRRect(
              borderRadius: DbRadius.rSm,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: c.surfaceAlt,
                valueColor: AlwaysStoppedAnimation(c.primary),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: DbSpace.x3),
            child: Center(
              child: Text('$answeredCount / $total',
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
                              isAr ? 'وضع المراجعة' : 'Review mode',
                              style: DbType.title.copyWith(color: c.text, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isAr
                                  ? 'أعد المحاولة على ${blocks.length} سؤال'
                                  : 'Retry ${blocks.length} question${blocks.length == 1 ? '' : 's'} you got wrong',
                              style: DbType.caption.copyWith(color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pushReplacementNamed(
                            context, '/school/lessons',
                            arguments: {'lessonId': widget.lessonId}),
                        child: Text(isAr ? 'إلغاء' : 'Cancel'),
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
                  final isInteractive = _interactiveTypes.contains(b.type);
                  final saved = _answeredMap[key];
                  final locked = saved != null;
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
                          _handleBlockAnswer(key, {
                            'isCorrect': isCorrect,
                            'score': score,
                            'answerJson': answerJson,
                          });
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            if (canFinish)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: DbSpace.x4, vertical: DbSpace.x3),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Icon(LucideIcons.checkCircle, color: c.primary, size: 20),
                      const SizedBox(width: DbSpace.x2 + 2),
                      Expanded(
                        child: Text(
                          total == 0
                              ? (isAr ? 'وصلت إلى نهاية الدرس' : 'You\'ve reached the end')
                              : (isAr ? 'أكملت جميع التمارين' : 'All exercises complete'),
                          style: DbType.title.copyWith(color: c.text, fontSize: 13.5),
                        ),
                      ),
                      DbButton(
                        label: isAr ? 'إنهاء الدرس' : 'Finish lesson',
                        loading: _finishing,
                        onPressed: _finishing ? null : _finish,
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

  // ─────────────────────────────────────────────────────────────
  //  Legacy item-by-item lesson (unchanged behavior)
  // ─────────────────────────────────────────────────────────────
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
            padding: const EdgeInsets.only(right: DbSpace.x3),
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
                alignment: Alignment.centerLeft,
                child: Text(_lesson!.title.toUpperCase(),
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
                      Expanded(
                        child: Text(
                          correct
                              ? (isAr ? '✅ إجابة صحيحة!' : '✅ Correct!')
                              : (isAr ? '❌ ليست صحيحة' : '❌ Not quite'),
                          style: DbType.titleLg.copyWith(
                            color: correct ? c.primary : c.danger,
                          ),
                        ),
                      ),
                      DbButton(
                        label: isLast
                            ? (isAr ? 'إنهاء' : 'Finish')
                            : (isAr ? 'متابعة' : 'Continue'),
                        variant: correct
                            ? DbButtonVariant.primary
                            : DbButtonVariant.danger,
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

class _LessonSkeleton extends StatelessWidget {
  const _LessonSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          SizedBox(height: DbSpace.x8),
          DbShimmer(child: DbSkeletonBox(height: 8)),
          SizedBox(height: DbSpace.x5),
          DbCourseCardSkeleton(),
        ],
      ),
    );
  }
}
