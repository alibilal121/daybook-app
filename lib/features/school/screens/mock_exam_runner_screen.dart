import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';
import '../widgets/renderers/renderer_registry.dart';
import 'mock_exam_result_screen.dart';

class MockExamRunnerScreen extends StatefulWidget {
  const MockExamRunnerScreen({super.key, required this.assessmentId});
  final String assessmentId;
  @override
  State<MockExamRunnerScreen> createState() => _MockExamRunnerScreenState();
}

class _MockExamRunnerScreenState extends State<MockExamRunnerScreen> {
  Map<String, dynamic>? _attempt;
  int _index = 0;
  final Map<String, Map<String, dynamic>> _answers = {};
  Timer? _timer;
  int _remaining = 3600;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final sp = context.read<SchoolProvider>();
    try {
      final started = await sp.startAssessment(widget.assessmentId);
      final attempt = await sp.getAttempt(started['attempt_id'] as String, lang);
      if (!mounted) return;
      setState(() {
        _attempt = attempt;
        _remaining = 3600;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _remaining = (_remaining - 1).clamp(0, 3600));
        if (_remaining <= 0) _submit(auto: true);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Load failed: $e')));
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
            title: const Text('Submit anyway?'),
            content: Text('You have $unanswered unanswered question(s).'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep going')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
            ],
          ),
        );
        if (ok != true) return;
      }
    }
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Submit failed: $e')));
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    if (_attempt == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final items = (_attempt!['items'] as List).cast<Map>();
    if (items.isEmpty) return const Scaffold(body: Center(child: Text('No items')));
    final item = items[_index];
    final mm = (_remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (_remaining % 60).toString().padLeft(2, '0');
    final isLast = _index == items.length - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('${_answers.length} / ${items.length} answered',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text('⏱ $mm:$ss',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _remaining < 300 ? Colors.red : Colors.black,
                  )),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (_, i) {
                final answered = _answers.containsKey(items[i]['id']);
                final isCurrent = i == _index;
                return InkWell(
                  onTap: () => setState(() => _index = i),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? const Color(0xFF059669)
                          : answered
                              ? const Color(0xFFD1FAE5)
                              : const Color(0xFFF4F4F5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text('${i + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12,
                          color: isCurrent ? Colors.white : Colors.black87,
                        )),
                  ),
                );
              },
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
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE4E4E7), width: 2)),
            ),
            child: SafeArea(
              top: false,
              child: Row(children: [
                OutlinedButton(
                  onPressed: _index == 0 ? null : () => setState(() => _index -= 1),
                  child: const Text('← Prev'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitting
                        ? null
                        : isLast
                            ? () => _submit()
                            : () => setState(() => _index += 1),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(isLast ? 'Submit exam' : 'Next →',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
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
