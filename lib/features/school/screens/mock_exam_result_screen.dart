import 'package:flutter/material.dart';

class MockExamResultScreen extends StatelessWidget {
  const MockExamResultScreen({
    super.key,
    required this.assessmentId,
    required this.result,
  });
  final String assessmentId;
  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final pct = (result['percent'] as num?)?.toInt() ?? 0;
    final score = result['score'];
    final maxScore = result['max_score'];
    final report = (result['report'] as Map?)?.cast<String, dynamic>() ?? {};
    final skillsMap = (report['skills'] as Map?)?.cast<String, dynamic>() ?? {};
    final skills = skillsMap.entries.map((e) {
      final s = (e.value as Map).cast<String, dynamic>();
      final total = (s['total'] as num?)?.toInt() ?? 0;
      final correct = (s['correct'] as num?)?.toInt() ?? 0;
      return {
        'id': e.key,
        'percent': total > 0 ? ((correct / total) * 100).round() : 0,
        'correct': correct,
        'total': total,
      };
    }).toList()
      ..sort((a, b) => (a['percent'] as int).compareTo(b['percent'] as int));

    final color = pct >= 80
        ? const Color(0xFF059669)
        : pct >= 60
            ? const Color(0xFFF59E0B)
            : const Color(0xFFE11D48);
    final emoji = pct >= 80 ? '🎉' : pct >= 60 ? '👍' : '💪';

    return Scaffold(
      appBar: AppBar(title: const Text('Exam result')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 8),
          Center(child: Text(emoji, style: const TextStyle(fontSize: 64))),
          const SizedBox(height: 12),
          const Center(
              child: Text('Exam complete',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
          const SizedBox(height: 20),
          Center(
            child: Text('$pct%',
                style: TextStyle(
                    fontSize: 56, fontWeight: FontWeight.w900, color: color)),
          ),
          Center(
              child: Text('$score / $maxScore correct',
                  style: const TextStyle(color: Colors.grey, fontSize: 14))),
          const SizedBox(height: 32),
          if (skills.isNotEmpty) ...[
            const Text('BY SKILL',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                    letterSpacing: 1.5)),
            const SizedBox(height: 12),
            ...skills.map((s) {
              final p = s['percent'] as int;
              final barColor = p < 60
                  ? Colors.red
                  : p < 80
                      ? Colors.orange
                      : Colors.green;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(s['id'] as String,
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                  color: Colors.grey))),
                      Text('$p%',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: barColor)),
                    ]),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: p / 100.0,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFE4E4E7),
                        valueColor: AlwaysStoppedAnimation(barColor),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${s['correct']} / ${s['total']} correct',
                        style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Back to school',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
