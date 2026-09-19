import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';
import '../widgets/renderers/renderer_registry.dart';
import 'lesson_reward_screen.dart';

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.lessonId});
  final String lessonId;
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  SchoolLessonDetail? _lesson;
  bool _loading = true;
  int _index = 0;
  Map<String, dynamic>? _feedback; // {isCorrect, score}
  Map<String, dynamic>? _finishResult;
  DateTime _startedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final l = await context.read<SchoolProvider>().loadLesson(widget.lessonId, lang);
      if (mounted) setState(() { _lesson = l; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleAnswer({
    required bool isCorrect, required double score,
    required Map<String, dynamic> answerJson, int? distractorIndex,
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

  Future<void> _next() async {
    if (_index + 1 >= _lesson!.items.length) {
      // Last item — call finishLesson and show reward screen
      try {
        final result = await context.read<SchoolProvider>()
            .finishLesson(widget.lessonId);
        if (!mounted) return;
        setState(() => _finishResult = result);
      } catch (e) {
        if (!mounted) return;
        // Fallback: just pop if the finish call fails
        Navigator.pop(context);
      }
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

    if (_finishResult != null) {
      return LessonRewardScreen(
        result: _finishResult!,
        lessonTitle: _lesson?.title ?? '',
        onSeeMap: () => Navigator.of(context).popUntil((r) => r.isFirst),
        onBackToSubjects: () => Navigator.pop(context),
      );
    }
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final isRtl = lang == 'ar' || lang == 'ku';

    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_lesson == null) return const Scaffold(body: Center(child: Text('Lesson not found')));
    if (_lesson!.notPublished) return Scaffold(
      appBar: AppBar(title: Text(_lesson!.title)),
      body: const Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [Text('🚧', style: TextStyle(fontSize: 52)), SizedBox(height: 12),
          Text('Coming soon', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))],
      )),
    );
    if (_lesson!.items.isEmpty) return Scaffold(
      appBar: AppBar(title: Text(_lesson!.title)),
      body: const Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [Text('📭', style: TextStyle(fontSize: 52)), SizedBox(height: 12),
          Text('No items yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))],
      )),
    );

    final item = _lesson!.items[_index];
    final isLast = _index == _lesson!.items.length - 1;
    final pct = ((_index + (_feedback != null ? 1 : 0)) / _lesson!.items.length);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor: const Color(0xFFE4E4E7),
                valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: Text('${_index + 1} / ${_lesson!.items.length}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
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
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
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
                    onAnswer: _handleAnswer,
                    locked: _feedback != null,
                  ),
                ),
              ),
            ),
            if (_feedback != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _feedback!['isCorrect'] == true ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                  border: Border(
                    top: BorderSide(
                      color: _feedback!['isCorrect'] == true ? const Color(0xFF10B981) : const Color(0xFFF43F5E),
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
                          _feedback!['isCorrect'] == true ? '✅ Correct!' : '❌ Not quite',
                          style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16,
                            color: _feedback!['isCorrect'] == true ? const Color(0xFF047857) : const Color(0xFFBE123C),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: _next,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _feedback!['isCorrect'] == true ? const Color(0xFF059669) : const Color(0xFFE11D48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(isLast ? 'Finish' : 'Continue',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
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
