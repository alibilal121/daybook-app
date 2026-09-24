import 'dart:async';
import 'package:flutter/material.dart';
import 'package:daybook_app/core/i18n/l10n.dart';
import 'renderer_registry.dart';

class TimedMockRenderer extends StatefulWidget {
  const TimedMockRenderer({super.key, required this.payload, required this.rtl,
    required this.onAnswer, required this.locked});
  final Map<String, dynamic> payload;
  final bool rtl;
  final AnswerCallback onAnswer;
  final bool locked;

  @override
  State<TimedMockRenderer> createState() => _TimedMockRendererState();
}

class _TimedMockRendererState extends State<TimedMockRenderer> {
  Timer? _timer;
  late int _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = (widget.payload['duration_seconds'] as num?)?.toInt() ?? 600;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.locked) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining = (_remaining - 1).clamp(0, 1 << 30));
    });
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = widget.payload;
    final mm = (_remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (_remaining % 60).toString().padLeft(2, '0');
    final items = (p['item_ids'] as List?) ?? [];

    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        children: [
          const Text('📝', style: TextStyle(fontSize: 52)),
          const SizedBox(height: 12),
          Text(p['title']?.toString() ?? context.t('school.mockExam'),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          if (p['description'] != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(p['description'], style: const TextStyle(color: Colors.grey), textAlign: TextAlign.center),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: _statCard(context.t('school.duration'), '$mm:$ss')),
            const SizedBox(width: 10),
            Expanded(child: _statCard(context.t('school.questions'), '${items.length}')),
          ]),
          const SizedBox(height: 20),
          if (!widget.locked) SizedBox(
            width: double.infinity, height: 48,
            child: ElevatedButton(
              onPressed: () => widget.onAnswer(
                isCorrect: true, score: 1,
                answerJson: {'acknowledged': true},
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(context.t('auto.begin_mock_exam'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
          if (widget.locked) Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              border: Border.all(color: const Color(0xFF10B981), width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(context.t('auto.exam_session_acknowledged'),
              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF065F46))),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE4E4E7), width: 2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: [
        Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      ]),
    );
  }
}
