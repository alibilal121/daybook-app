import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';
import 'lesson_screen.dart';

class SubjectHomeScreen extends StatefulWidget {
  const SubjectHomeScreen({super.key, required this.gradeId, required this.subjectId, required this.subjectName});
  final String gradeId;
  final String subjectId;
  final String subjectName;

  @override
  State<SubjectHomeScreen> createState() => _SubjectHomeScreenState();
}

class _SubjectHomeScreenState extends State<SubjectHomeScreen> {
  List<SchoolTerm>? _terms;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final terms = await context.read<SchoolProvider>().loadSubjectTree(widget.gradeId, widget.subjectId, lang);
      if (mounted) setState(() { _terms = terms; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.subjectName)),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _terms == null || _terms!.isEmpty
          ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No content published yet.', style: TextStyle(color: Colors.grey))))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final term in _terms!) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(term.name.toUpperCase(),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
                  ),
                  for (final unit in term.units) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(unit.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  const SizedBox(height: 4),
                                  Text('${unit.lessons.length} lesson${unit.lessons.length == 1 ? '' : 's'}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                ],
                              ),
                            ),
                            for (final l in unit.lessons)
                              ListTile(
                                leading: Container(
                                  width: 40, height: 40,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFD1FAE5),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(Icons.play_arrow, color: Color(0xFF059669)),
                                ),
                                title: Text(l.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text('${l.itemCount} item${l.itemCount == 1 ? '' : 's'} · ${l.estimatedMinutes} min'),
                                trailing: const Icon(Icons.arrow_forward, size: 18),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => LessonScreen(lessonId: l.id)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}
