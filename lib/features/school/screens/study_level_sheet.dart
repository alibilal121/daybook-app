import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../services/school_api.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';

import '../../../core/i18n/l10n.dart';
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
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = false; });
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
      setState(() { _loading = false; _error = true; });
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
        SnackBar(content: Text(context.t('auto.saved'))),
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
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(t.t('profile.studyLevel'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x4),
                child: DbListSkeleton(rows: 5, showAvatar: false),
              )
            : _error
            ? DbEmptyState(
                key: const ValueKey('error'),
                icon: LucideIcons.cloudOff,
                title: context.t('auto.couldnt_load_study_levels'),
                body: context.t('auto.check_your_connection_and_try_again'),
                actionLabel: t.t('common.retry'),
                onAction: _load,
              )
            : ListView(
                key: const ValueKey('loaded'),
                padding: const EdgeInsets.all(DbSpace.x4),
                children: [
                  Text(
                    t.t('profile.pickGrade'),
                    style: DbType.titleLg.copyWith(color: c.text),
                  ),
                  const SizedBox(height: DbSpace.x3),
                  DbCard(
                    padding: EdgeInsets.zero,
                    child: RadioGroup<String>(
                      groupValue: _selectedGrade,
                      onChanged: (v) {
                        setState(() {
                          _selectedGrade = v;
                          _selectedBranch = null;
                        });
                        if (v != null) _loadBranches(v);
                      },
                      child: Column(
                        children: [
                          for (var i = 0; i < _grades.length; i++) ...[
                            _gradeTile(c, _grades[i]),
                            if (i < _grades.length - 1)
                              Divider(height: 1, color: c.border),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_branches.isNotEmpty) ...[
                    const SizedBox(height: DbSpace.x6),
                    Text(
                      t.t('profile.pickBranch'),
                      style: DbType.titleLg.copyWith(color: c.text),
                    ),
                    const SizedBox(height: DbSpace.x3),
                    DbCard(
                      padding: EdgeInsets.zero,
                      child: RadioGroup<String>(
                        groupValue: _selectedBranch,
                        onChanged: (v) => setState(() => _selectedBranch = v),
                        child: Column(
                          children: [
                            for (var i = 0; i < _branches.length; i++) ...[
                              _branchTile(c, _branches[i]),
                              if (i < _branches.length - 1)
                                Divider(height: 1, color: c.border),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: DbSpace.x6),
                  DbButton(
                    label: t.t('common.save'),
                    expand: true,
                    size: DbButtonSize.lg,
                    loading: _saving,
                    onPressed:
                        (_selectedGrade != null && !_saving) ? _save : null,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _gradeTile(DbColors c, Map<String, dynamic> g) {
    final id = g['id'].toString();
    final name = (g['name'] ?? g['code'] ?? '').toString();
    final selected = id == _selectedGrade;
    return RadioListTile<String>(
      value: id,
      title: Text(name, style: DbType.body.copyWith(color: c.text)),
      selected: selected,
      activeColor: c.primary,
    );
  }

  Widget _branchTile(DbColors c, Map<String, dynamic> b) {
    final id = b['id'].toString();
    final name = (b['name'] ?? b['code'] ?? '').toString();
    return RadioListTile<String>(
      value: id,
      title: Text(name, style: DbType.body.copyWith(color: c.text)),
      activeColor: c.primary,
    );
  }
}
