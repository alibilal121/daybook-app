import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import '../widgets/renderers/renderer_registry.dart';
import 'mock_exam_result_screen.dart';

class MockExamRunnerScreen extends StatefulWidget {
  const MockExamRunnerScreen({
    super.key,
    required this.assessmentId,
    this.durationMinutes,
  });
  final String assessmentId;
  /// Time limit for this exam, as shown on the exam list. Falls back to 60
  /// minutes if not supplied (e.g. deep-linked without going through the
  /// list screen).
  final int? durationMinutes;
  @override
  State<MockExamRunnerScreen> createState() => _MockExamRunnerScreenState();
}

class _MockExamRunnerScreenState extends State<MockExamRunnerScreen> {
  Map<String, dynamic>? _attempt;
  int _index = 0;
  final Map<String, Map<String, dynamic>> _answers = {};
  Timer? _timer;
  // Set in initState — must not read `widget` from a field initializer,
  // since `widget` isn't attached to the State yet at that point.
  late int _totalSeconds;
  late int _remaining;
  late DateTime _deadline;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _totalSeconds = (widget.durationMinutes ?? 60) * 60;
    _remaining = _totalSeconds;
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Anchors the countdown to a wall-clock deadline (rather than merely
  /// decrementing a counter once per tick) so it stays correct even if the
  /// periodic callback is suspended while the app is backgrounded.
  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final left = _deadline.difference(DateTime.now()).inSeconds;
      setState(() => _remaining = left.clamp(0, _totalSeconds));
      if (_remaining <= 0) _submit(auto: true);
    });
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final sp = context.read<SchoolProvider>();
    try {
      final started = await sp.startAssessment(widget.assessmentId);
      final attempt = await sp.getAttempt(started['attempt_id'] as String, lang);
      if (!mounted) return;
      _deadline = DateTime.now().add(Duration(seconds: _totalSeconds));
      setState(() {
        _attempt = attempt;
        _remaining = _totalSeconds;
      });
      _startTimer();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('ui.load_failed'))));
        Navigator.pop(context);
      }
    }
  }

  Future<void> _submit({bool auto = false}) async {
    if (_submitting) return;
    if (!auto) {
      final items = (_attempt!['items'] as List).cast<Map>();
      final unanswered = items.where((it) => !_answers.containsKey(it['id'])).length;
      if (unanswered > 0) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(context.t('auto.submit_anyway')),
            content: Text(context.t('ui.you_have_unanswered_question_s', {'v0': (unanswered).toString()})),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('auto.keep_going'))),
              TextButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('auto.submit'))),
            ],
          ),
        );
        if (ok != true || !mounted) return;
      }
    }
    _timer?.cancel();
    setState(() => _submitting = true);
    final sp = context.read<SchoolProvider>();
    final items = (_attempt!['items'] as List).cast<Map>();
    final answers = items.map((it) => {
      'item_id': it['id'],
      'answer_json': (_answers[it['id']]?['answer_json']) ?? {},
    }).toList();
    try {
      final result = await sp.submitAttempt(_attempt!['attempt_id'] as String, answers);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MockExamResultScreen(
            assessmentId: widget.assessmentId,
            result: result,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('ui.submit_failed'))));
        setState(() => _submitting = false);
        // Submit didn't go through — resume the clock so a manual retry
        // (or the auto-submit at 0:00) can still happen.
        if (_remaining > 0) _startTimer();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    if (_attempt == null) {
      return const Scaffold(
        body: Padding(
          padding: EdgeInsets.all(DbSpace.x4),
          child: DbCourseCardSkeleton(),
        ),
      );
    }
    final items = (_attempt!['items'] as List).cast<Map>();
    if (items.isEmpty) {
      return Scaffold(
        body: DbEmptyState(icon: LucideIcons.inbox, title: context.t('auto.no_items')),
      );
    }
    final item = items[_index];
    final mm = (_remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (_remaining % 60).toString().padLeft(2, '0');
    final isLast = _index == items.length - 1;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.x),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(context.t('ui.answered', {'v0': (_answers.length).toString(), 'v1': (items.length).toString()}),
            style: DbType.title.copyWith(color: c.text, fontSize: 14)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: DbSpace.x3),
            child: Center(
              child: Row(
                children: [
                  Icon(LucideIcons.timer, size: 16,
                      color: _remaining < 300 ? c.danger : c.textMuted),
                  const SizedBox(width: 4),
                  Text('$mm:$ss',
                      style: DbType.titleLg.copyWith(
                        color: _remaining < 300 ? c.danger : c.text,
                        fontSize: 16,
                      )),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                  horizontal: DbSpace.x3, vertical: DbSpace.x1 + 2),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (_, i) {
                final answered = _answers.containsKey(items[i]['id']);
                final isCurrent = i == _index;
                return InkWell(
                  onTap: () => setState(() => _index = i),
                  borderRadius: DbRadius.rMd,
                  child: Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? c.primary
                          : answered
                              ? c.primarySubtle
                              : c.surfaceAlt,
                      borderRadius: DbRadius.rMd,
                    ),
                    alignment: Alignment.center,
                    child: Text('${i + 1}',
                        style: DbType.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isCurrent ? c.primaryFg : c.text,
                        )),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(DbSpace.x4),
              child: DbCard(
                padding: const EdgeInsets.all(DbSpace.x5),
                child: buildRenderer(
                  templateCode: item['template_code'] as String,
                  payload: (item['payload'] as Map).cast<String, dynamic>(),
                  lang: lang,
                  onAnswer: ({required isCorrect, required score, required answerJson, int? distractorIndex}) {
                    setState(() => _answers[item['id']] = {'answer_json': answerJson});
                  },
                  locked: false,
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(DbSpace.x3),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(children: [
                DbButton(
                  label: context.t('auto.prev'),
                  icon: LucideIcons.arrowLeft,
                  variant: DbButtonVariant.secondary,
                  onPressed: _index == 0 ? null : () => setState(() => _index -= 1),
                ),
                const SizedBox(width: DbSpace.x2),
                Expanded(
                  child: DbButton(
                    label: isLast ? context.t('auto.submit_exam') : context.t('common.next'),
                    icon: isLast ? null : LucideIcons.arrowRight,
                    expand: true,
                    loading: _submitting,
                    onPressed: _submitting
                        ? null
                        : isLast
                            ? () => _submit()
                            : () => setState(() => _index += 1),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
