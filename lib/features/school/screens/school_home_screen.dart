import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';
import 'subject_home_screen.dart';
import 'mastery_screen.dart';
import 'mock_exam_list_screen.dart';
import 'review_screen.dart';

class SchoolHomeScreen extends StatefulWidget {
  const SchoolHomeScreen({super.key});
  @override
  State<SchoolHomeScreen> createState() => _SchoolHomeScreenState();
}

class _SchoolHomeScreenState extends State<SchoolHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    context.read<SchoolProvider>().load(lang: lang);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SchoolProvider>();

    if (p.loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎓 School Curriculum'),
        actions: [
          if (p.isEnrolled)
            IconButton(
              icon: const Icon(Icons.bar_chart),
              tooltip: 'My mastery',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MasteryScreen()),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _load(),
        child: p.isEnrolled ? _buildEnrolled(context, p) : _buildPicker(context, p),
      ),
    );
  }

  Widget _buildPicker(BuildContext context, SchoolProvider p) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Pick your grade to start studying for the ministerial exams.',
            style: TextStyle(fontSize: 15, color: Colors.grey),
          ),
        ),
        const SizedBox(height: 8),
        ...p.grades.map((g) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade300, width: 2),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              leading: Text(g.isExamYear ? '⭐' : '📘', style: const TextStyle(fontSize: 28)),
              title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              subtitle: g.isExamYear
                  ? const Text('EXAM YEAR', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 11))
                  : null,
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await p.enroll(g.id);
                if (context.mounted) _load();
              },
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildEnrolled(BuildContext context, SchoolProvider p) {
    final gradeId = p.curriculum!['grade_id'] as String;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            gradeId.replaceFirst('grade-', 'Grade '),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Card(
            color: const Color(0xFFECFDF5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFF10B981), width: 2),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MockExamListScreen())),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(children: [
                  const Icon(Icons.assignment, color: Color(0xFF059669), size: 32),
                  const SizedBox(width: 16),
                  const Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('📝 Mock exams',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF065F46))),
                      SizedBox(height: 4),
                      Text('Timed exams like the ministerial format',
                          style: TextStyle(fontSize: 13, color: Color(0xFF059669))),
                    ],
                  )),
                  const Icon(Icons.play_arrow, color: Color(0xFF059669), size: 30),
                ]),
              ),
            ),
          ),
        ),
        if (p.reviewDue > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Card(
              color: const Color(0xFFF3E8FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFC4B5FD), width: 2),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReviewScreen()),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Icon(Icons.event_repeat, color: Color(0xFF7C3AED), size: 32),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '📅 ${p.reviewDue} skill${p.reviewDue == 1 ? '' : 's'} due for review',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF5B21B6)),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Keep mastered skills sharp',
                              style: TextStyle(fontSize: 13, color: Color(0xFF7C3AED)),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.play_arrow, color: Color(0xFF7C3AED), size: 30),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 16, bottom: 8),
          child: Text('SUBJECTS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
        ),
        if (p.subjects.isEmpty)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: Text('No published content for your grade yet.', style: TextStyle(color: Colors.grey))),
          )
        else
          ...p.subjects.map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade300, width: 2),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                leading: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: _hexColor(s.color) ?? const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    s.name.isNotEmpty ? s.name[0] : '?',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${s.lessonCount} lesson${s.lessonCount == 1 ? '' : 's'}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SubjectHomeScreen(gradeId: gradeId, subjectId: s.id, subjectName: s.name),
                  ),
                ),
              ),
            ),
          )),
      ],
    );
  }

  Color? _hexColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final h = hex.replaceFirst('#', '');
    if (h.length != 6) return null;
    return Color(int.parse('FF$h', radix: 16));
  }
}
