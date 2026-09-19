import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';

class SkillDetailScreen extends StatefulWidget {
  const SkillDetailScreen({super.key, required this.skillId});
  final String skillId;
  @override
  State<SkillDetailScreen> createState() => _SkillDetailScreenState();
}

class _SkillDetailScreenState extends State<SkillDetailScreen> {
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final sp = context.read<SchoolProvider>();
    try {
      final d = await sp.skillDetail(widget.skillId, lang);
      if (mounted) setState(() => _data = d);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_data == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final skill = _data!['skill'] as Map;
    final mastery = _data!['mastery'] as Map?;
    final stats = (_data!['stats'] as Map?) ?? {};
    final lessons = (_data!['lessons'] as List?) ?? [];
    final score = mastery != null ? ((mastery['mastery_score'] as num?)?.toDouble() ?? 0) * 100 : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Skill detail')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(skill['code'] ?? '', style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(skill['title'] ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('MASTERY',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
                const SizedBox(height: 8),
                Text('${score.round()}%',
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900)),
                Text('${stats['correct']} / ${stats['attempts']} correct',
                    style: const TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (score / 100).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(
                      score >= 80 ? Colors.green : score >= 60 ? Colors.blue : Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (lessons.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text('LESSONS THAT TEACH THIS',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
            const SizedBox(height: 8),
            ...lessons.map<Widget>((l) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(l['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            )),
          ],
        ],
      ),
    );
  }
}
