import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';

class MasteryScreen extends StatefulWidget {
  const MasteryScreen({super.key});
  @override
  State<MasteryScreen> createState() => _MasteryScreenState();
}

class _MasteryScreenState extends State<MasteryScreen> {
  List<SchoolMastery>? _rows;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final rows = await context.read<SchoolProvider>().loadMastery(lang);
      if (mounted) setState(() { _rows = rows; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _stateColor(String s) {
    switch (s) {
      case 'mastered': return const Color(0xFFD1FAE5);
      case 'practiced': return const Color(0xFFDBEAFE);
      case 'learning': return const Color(0xFFFEF3C7);
      case 'needs_review': return const Color(0xFFFEE2E2);
      default: return const Color(0xFFF3F4F6);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('📊 My mastery')),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _rows == null || _rows!.isEmpty
          ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Complete a lesson to start tracking mastery.', style: TextStyle(color: Colors.grey))))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _rows!.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final m = _rows![i];
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.grey.shade300)),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: _stateColor(m.state), borderRadius: BorderRadius.circular(8)),
                              child: Text(m.state.replaceAll('_', ' '),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                            const Spacer(),
                            Text('${(m.score * 100).round()}% · ${m.evidence} attempts',
                              style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
