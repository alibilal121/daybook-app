import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/school_api.dart';
import '../../../providers/locale_provider.dart';
import '../../../theme/app_theme.dart';

class StudyLevelSheet extends StatefulWidget {
  const StudyLevelSheet({super.key});
  @override
  State<StudyLevelSheet> createState() => _StudyLevelSheetState();
}

class _StudyLevelSheetState extends State<StudyLevelSheet> {
  List<Map<String, dynamic>> _grades = [];
  List<Map<String, dynamic>> _branches = [];
  String? _selectedGrade;
  String? _selectedBranch;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final api = SchoolApi(context.read());
      final grades = await api.listGrades(lang);
      if (!mounted) return;
      setState(() {
        _grades = grades;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _loadBranches(String gradeId) async {
    try {
      final api = context.read();
      final r = await api.get('/school/branches?grade_id=$gradeId');
      if (!mounted) return;
      setState(() {
        _branches = (r.data as List).cast<Map<String, dynamic>>();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _branches = []);
    }
  }

  Future<void> _save() async {
    if (_selectedGrade == null) return;
    setState(() => _saving = true);
    try {
      final api = SchoolApi(context.read());
      await api.enroll(_selectedGrade!, branchId: _selectedBranch);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ Saved')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(title: Text(t.t('profile.studyLevel'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(t.t('profile.pickGrade'),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 12),
                ..._grades.map((g) {
                  final id = g['id'].toString();
                  final name = (g['name'] ?? g['code'] ?? '').toString();
                  final selected = id == _selectedGrade;
                  return RadioListTile<String>(
                    value: id,
                    groupValue: _selectedGrade,
                    onChanged: (v) {
                      setState(() {
                        _selectedGrade = v;
                        _selectedBranch = null;
                      });
                      if (v != null) _loadBranches(v);
                    },
                    title: Text(name),
                    selected: selected,
                  );
                }).toList(),
                if (_branches.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(t.t('profile.pickBranch'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 12),
                  ..._branches.map((b) {
                    final id = b['id'].toString();
                    final name = (b['name'] ?? b['code'] ?? '').toString();
                    return RadioListTile<String>(
                      value: id,
                      groupValue: _selectedBranch,
                      onChanged: (v) => setState(() => _selectedBranch = v),
                      title: Text(name),
                    );
                  }).toList(),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: (_selectedGrade != null && !_saving) ? _save : null,
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Text(t.t('common.save')),
                  ),
                ),
              ],
            ),
    );
  }
}
