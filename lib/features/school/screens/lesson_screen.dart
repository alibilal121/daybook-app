import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/locale_provider.dart';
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
    } catch (_) {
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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_lesson == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('❌', style: TextStyle(fontSize: 52)),
              const SizedBox(height: 12),
              Text(isAr ? 'لم يتم العثور على الدرس' : 'Lesson not found',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(isAr ? 'رجوع' : 'Back'),
              ),
            ],
          ),
        ),
      );
    }
    if (_lesson!.notPublished) {
      return Scaffold(
        appBar: AppBar(title: Text(_lesson!.title)),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🚧', style: TextStyle(fontSize: 52)),
              const SizedBox(height: 12),
              Text(isAr ? 'قريباً' : 'Coming soon',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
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
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('📭', style: TextStyle(fontSize: 52)),
              const SizedBox(height: 12),
              Text(isAr ? 'لا توجد أسئلة بعد' : 'No items yet',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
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
        return Scaffold(
          backgroundColor: const Color(0xFFECFDF5),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🎉', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 12),
                  Text(
                    isAr ? 'لا توجد أخطاء!' : 'No mistakes!',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr ? 'أجبت على كل الأسئلة بشكل صحيح.' : 'You got every question right.',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    ),
                    onPressed: () => Navigator.pushReplacementNamed(
                        context, '/school/lessons',
                        arguments: {'lessonId': widget.lessonId}),
                    child: Text(isAr ? 'عد إلى الدرس' : 'Back to lesson'),
                  ),
                ],
              ),
            ),
          ),
        );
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

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black54),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_lesson!.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: const Color(0xFFE4E4E7),
                valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text('$answeredCount / $total',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          children: [
            if (_isRetryMode)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  border: Border.all(color: const Color(0xFFF59E0B), width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.refresh, color: Color(0xFFB45309), size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'وضع المراجعة' : 'Review mode',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, color: Color(0xFF78350F)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isAr
                                ? 'أعد المحاولة على ${blocks.length} سؤال'
                                : 'Retry ${blocks.length} question${blocks.length == 1 ? '' : 's'} you got wrong',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF92400E)),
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
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: blocks.length,
                itemBuilder: (context, i) {
                  final b = blocks[i];
                  final key = _keyOfBlock(b);
                  final isInteractive = _interactiveTypes.contains(b.type);
                  final saved = _answeredMap[key];
                  final locked = saved != null;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFE4E4E7)),
                        borderRadius: BorderRadius.circular(18),
                      ),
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE4E4E7))),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Color(0xFF059669), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          total == 0
                              ? (isAr ? 'وصلت إلى نهاية الدرس' : 'You\'ve reached the end')
                              : (isAr ? 'أكملت جميع التمارين' : 'All exercises complete'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, color: Colors.black87),
                        ),
                      ),
                      FilledButton(
                        onPressed: _finishing ? null : _finish,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _finishing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : Text(isAr ? 'إنهاء الدرس' : 'Finish lesson',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, color: Colors.white)),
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

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: const Color(0xFFE4E4E7),
            valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text('${_index + 1} / ${_lesson!.items.length}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.grey)),
            ),
          ),
        ],
      ),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(_lesson!.title.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        letterSpacing: 1.5)),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE4E4E7)),
                    borderRadius: BorderRadius.circular(18),
                  ),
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
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _feedback!['isCorrect'] == true
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFEF2F2),
                  border: Border(
                    top: BorderSide(
                      color: _feedback!['isCorrect'] == true
                          ? const Color(0xFF10B981)
                          : const Color(0xFFF43F5E),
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
                          _feedback!['isCorrect'] == true
                              ? (isAr ? '✅ إجابة صحيحة!' : '✅ Correct!')
                              : (isAr ? '❌ ليست صحيحة' : '❌ Not quite'),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: _feedback!['isCorrect'] == true
                                ? const Color(0xFF047857)
                                : const Color(0xFFBE123C),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: _nextItem,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _feedback!['isCorrect'] == true
                                ? const Color(0xFF059669)
                                : const Color(0xFFE11D48),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(
                            isLast
                                ? (isAr ? 'إنهاء' : 'Finish')
                                : (isAr ? 'متابعة' : 'Continue'),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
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
