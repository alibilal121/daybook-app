import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';
import 'mock_exam_runner_screen.dart';

class MockExamListScreen extends StatefulWidget {
  const MockExamListScreen({super.key});
  @override
  State<MockExamListScreen> createState() => _MockExamListScreenState();
}

class _MockExamListScreenState extends State<MockExamListScreen> {
  List<Map<String, dynamic>>? _exams;
  String? _gradeId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final sp = context.read<SchoolProvider>();
    final cur = sp.curriculum;
    final gradeId = cur?['grade_id'] as String?;
    if (gradeId == null) {
      setState(() => _exams = []);
      return;
    }
    setState(() => _gradeId = gradeId);
    try {
      final exams = await sp.listAssessments(gradeId, lang);
      if (mounted) setState(() => _exams = exams);
    } catch (_) {
      if (mounted) setState(() => _exams = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('📝 Mock exams')),
      body: _exams == null
          ? const Center(child: CircularProgressIndicator())
          : _exams!.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No mock exams published yet for your grade.',
                        style: TextStyle(color: Colors.grey), textAlign: TextAlign.center),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _exams!.length,
                  itemBuilder: (_, i) {
                    final e = _exams![i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300, width: 2),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (e['kind'] ?? '').toString().toUpperCase(),
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1),
                            ),
                            const SizedBox(height: 6),
                            Text(e['title'] ?? e['title_en'] ?? e['code'],
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            Row(children: [
                              Text('⏱ ${e['duration_minutes']} min',
                                  style: const TextStyle(color: Colors.grey, fontSize: 13)),
                              const SizedBox(width: 16),
                              Text('📊 ${e['blueprint_count']} sections',
                                  style: const TextStyle(color: Colors.grey, fontSize: 13)),
                            ]),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: ElevatedButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => MockExamRunnerScreen(assessmentId: e['id']),
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF059669),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text('Start exam',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                              ),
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
