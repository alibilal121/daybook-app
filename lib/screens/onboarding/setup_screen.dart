import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../providers/learning_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/prefs_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import 'setup_text.dart';

enum _Step { language, school, grade, branch, level, test, goal }

/// New-user setup, same steps as the web app (pages/onboarding/Setup.jsx):
/// learning language → school status (+ grade/branch) → level (or a quick
/// test) → weekly word goal. School stays hidden for learners not in school.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.onFinished});
  final VoidCallback onFinished;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

const _flags = <String, String>{
  'Chinese': '🇨🇳', 'Mandarin': '🇨🇳', 'Spanish': '🇪🇸', 'French': '🇫🇷',
  'German': '🇩🇪', 'Italian': '🇮🇹', 'Japanese': '🇯🇵', 'Korean': '🇰🇷',
  'Arabic': '🇸🇦', 'Turkish': '🇹🇷', 'English': '🇬🇧', 'Russian': '🇷🇺',
  'Portuguese': '🇵🇹', 'Hindi': '🇮🇳',
};
// Arabic names of the learning languages (English name is the stable key). Mirrors daybook-web i18n/languages.js.
const _languageAr = <String, String>{
  'Arabic': 'العربية', 'Chinese': 'الصينية', 'Mandarin': 'الماندرين', 'English': 'الإنجليزية',
  'French': 'الفرنسية', 'German': 'الألمانية', 'Spanish': 'الإسبانية', 'Turkish': 'التركية',
  'Japanese': 'اليابانية', 'Korean': 'الكورية', 'Italian': 'الإيطالية', 'Russian': 'الروسية',
  'Portuguese': 'البرتغالية', 'Hindi': 'الهندية',
};
const _levels = ['Beginner', 'Elementary', 'Intermediate', 'Advanced'];
const _goals = [25, 50, 100, 200, 300];

class _SetupScreenState extends State<SetupScreen> {
  late _Step _step;
  late final bool _hadLanguage;
  String? _language; // English key, e.g. "Spanish"
  String? _courseId;
  String? _mode; // 'student' | 'none'
  List<Map<String, dynamic>> _grades = [];
  List<Map<String, dynamic>> _branches = [];
  String? _gradeId;
  String? _level;
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _answers = [];
  int _qi = 0;
  Map<String, dynamic>? _result;
  int _goal = 50;
  bool _busy = false;
  bool _error = false;

  bool get _ar => context.read<LocaleProvider>().current.code == 'ar';

  /// Server copy (`setup.<id>`) wins; the bundled en/ar table is the fallback.
  String _q(String id, [Map<String, Object> vars = const {}]) {
    final key = 'setup.$id';
    final strings = context.strings;
    var out = strings.has(key) ? strings.t(key) : (kSetupText[id]?[_ar ? 1 : 0] ?? id);
    vars.forEach((k, v) => out = out.replaceAll('{$k}', '$v'));
    return out;
  }

  ApiClient get _api => context.read<ApiClient>();

  @override
  void initState() {
    super.initState();
    final lp = context.read<LearningProvider>();
    _hadLanguage = lp.learningLang != null;
    _language = lp.learningLang;
    _step = _hadLanguage ? _Step.school : _Step.language;
    WidgetsBinding.instance.addPostFrameCallback((_) => lp.loadCourses());
  }

  List<_Step> get _steps => [
        if (!_hadLanguage) _Step.language,
        _Step.school,
        if (_mode == 'student') _Step.grade,
        _Step.level,
        _Step.goal,
      ];

  int get _stepNo {
    final s = _step == _Step.branch
        ? _Step.grade
        : _step == _Step.test
            ? _Step.level
            : _step;
    final i = _steps.indexOf(s);
    return i < 0 ? 1 : i + 1;
  }

  String _languageLabel(String name) => _ar ? (_languageAr[name] ?? name) : name;

  Future<void> _run(Future<void> Function() fn) async {
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      await fn();
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
    if (mounted) setState(() => _busy = false);
  }

  String? _courseFor(String language) {
    for (final c in context.read<LearningProvider>().courses) {
      if (c.language == language) return c.id;
    }
    return null;
  }

  Future<void> _saveLanguage() => _run(() async {
        final lp = context.read<LearningProvider>();
        await lp.setLearningLang(_language);
        _courseId = _courseFor(_language!);
        if (_courseId != null) await lp.setLearningCourseId(_courseId);
        setState(() => _step = _Step.school);
      });

  Future<void> _saveSchool() => _run(() async {
        if (_mode == 'none') {
          await _api.post('/onboarding/school', data: {'mode': 'none'});
          if (!mounted) return;
          context.read<PrefsProvider>().markSchoolMode('none');
          setState(() => _step = _Step.level);
        } else {
          final r = await _api.get('/school/grades', queryParams: {'lang': _ar ? 'ar' : 'en'});
          _grades = List<Map<String, dynamic>>.from(r.data as List);
          setState(() => _step = _Step.grade);
        }
      });

  Future<void> _pickGrade(Map<String, dynamic> g) async {
    _gradeId = g['id'].toString();
    await _run(() async {
      try {
        final r = await _api.get('/school/branches',
            queryParams: {'grade_id': _gradeId, 'lang': _ar ? 'ar' : 'en'});
        final list = List<Map<String, dynamic>>.from(r.data as List);
        if (list.isNotEmpty) {
          _branches = list;
          setState(() => _step = _Step.branch);
          return;
        }
      } catch (_) {/* most grades have no branches */}
      await _saveGrade(null);
    });
  }

  Future<void> _saveGrade(String? branchId) async {
    await _api.post('/onboarding/school',
        data: {'mode': 'student', 'gradeId': _gradeId, 'branchId': branchId});
    if (!mounted) return;
    context.read<PrefsProvider>().markSchoolMode('student');
    setState(() => _step = _Step.level);
  }

  Future<void> _saveLevel(String level) => _run(() async {
        if (_courseId != null) {
          await _api.post('/onboarding/level', data: {'courseId': _courseId, 'level': level});
        }
        setState(() {
          _level = level;
          _step = _Step.goal;
        });
      });

  Future<void> _startTest() => _run(() async {
        final r = await _api.get('/onboarding/placement', queryParams: {'courseId': _courseId});
        _questions = List<Map<String, dynamic>>.from((r.data['questions'] as List?) ?? []);
        _answers = [];
        _qi = 0;
        _result = null;
        setState(() => _step = _Step.test);
      });

  Future<void> _answer(String? option) async {
    final cur = _questions[_qi];
    if (option != null) _answers.add({'exerciseId': cur['id'], 'answer': option});
    if (_qi + 1 < _questions.length) {
      setState(() => _qi++);
      return;
    }
    await _run(() async {
      if (_answers.isEmpty) {
        _result = {'level': 'beginner', 'correct': 0, 'total': _questions.length};
      } else {
        final r = await _api.post('/onboarding/placement',
            data: {'courseId': _courseId, 'answers': _answers});
        _result = {...Map<String, dynamic>.from(r.data as Map), 'total': _questions.length};
      }
    });
    if (mounted) setState(() {});
  }

  Future<void> _finish() => _run(() async {
        final ok = await context.read<PrefsProvider>().setWeeklyGoal(_goal);
        if (!ok) throw Exception('goal');
        widget.onFinished();
      });

  void _back() {
    setState(() {
      switch (_step) {
        case _Step.branch:
          _step = _Step.grade;
        case _Step.grade:
          _step = _Step.school;
        case _Step.level:
          _step = _mode == 'student' ? _Step.grade : _Step.school;
        case _Step.test:
        case _Step.goal:
          _step = _Step.level;
        default:
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final total = _steps.length;
    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: _stepNo / total,
                    minHeight: 6,
                    backgroundColor: p.line,
                    color: p.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(_q('step', {'n': _stepNo, 'total': total}),
                      style: TextStyle(fontSize: 12, color: p.slate)),
                ),
                const SizedBox(height: 16),
                ..._body(p),
                if (_error)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_q('failed'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.danger, fontSize: 13)),
                  ),
                if (_step != (_hadLanguage ? _Step.school : _Step.language) && !_busy)
                  TextButton(onPressed: _back, child: Text(_q('back'))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(AppPalette p, String title, [String? sub]) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(children: [
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2, color: p.ink)),
          if (sub != null) ...[
            const SizedBox(height: 8),
            Text(sub, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: p.slate)),
          ],
        ]),
      );

  Widget _next(VoidCallback? onTap, {String? label}) => Padding(
        padding: const EdgeInsets.only(top: 20),
        child: DuoButton(
          label: _busy ? _q('saving') : (label ?? _q('next')),
          onPressed: _busy ? null : onTap,
          variant: DuoButtonVariant.secondary,
          size: DuoButtonSize.lg,
          fullWidth: true,
        ),
      );

  List<Widget> _body(AppPalette p) {
    switch (_step) {
      case _Step.language:
        final langs = <String>{
          for (final c in context.watch<LearningProvider>().courses) c.language,
        }.toList();
        return [
          _title(p, _q('langTitle'), _q('langSub')),
          for (final n in langs)
            _Option(p, selected: _language == n, icon: _flags[n] ?? '🌐', title: _languageLabel(n), onTap: () => setState(() => _language = n)),
          _next(_language == null ? null : _saveLanguage),
        ];
      case _Step.school:
        return [
          _title(p, _q('schoolTitle'), _q('schoolSub')),
          _Option(p, selected: _mode == 'student', icon: '🎓', title: _q('schoolYes'), sub: _q('schoolYesSub'), onTap: () => setState(() => _mode = 'student')),
          _Option(p, selected: _mode == 'none', icon: '📚', title: _q('schoolNo'), sub: _q('schoolNoSub'), onTap: () => setState(() => _mode = 'none')),
          _next(_mode == null ? null : _saveSchool),
        ];
      case _Step.grade:
        return [
          _title(p, _q('gradeTitle')),
          for (final g in _grades)
            _Option(p, selected: _gradeId == g['id'].toString(), title: (_ar ? g['name_ar'] ?? g['name_en'] : g['name_en'] ?? g['name_ar']).toString(), onTap: _busy ? null : () => _pickGrade(g)),
        ];
      case _Step.branch:
        return [
          _title(p, _q('branchTitle')),
          for (final b in _branches)
            _Option(p, title: (_ar ? b['name_ar'] ?? b['name_en'] : b['name_en'] ?? b['name_ar']).toString(), onTap: _busy ? null : () => _run(() => _saveGrade(b['id'].toString()))),
        ];
      case _Step.level:
        final name = _language == null ? '' : _languageLabel(_language!);
        return [
          _title(p, _q('levelTitle', {'lang': name}), _q('levelSub')),
          for (final l in _levels)
            _Option(p, selected: _level == l.toLowerCase(), title: _q('lv$l', {'lang': name}), sub: _q('lv${l}Sub'), onTap: _busy ? null : () => _saveLevel(l.toLowerCase())),
          if (_courseId != null)
            TextButton(onPressed: _busy ? null : _startTest, child: Text(_q('takeTest'))),
        ];
      case _Step.test:
        if (_questions.isEmpty) {
          return [
            _title(p, _q('testTitle')),
            Text(_q('testEmpty'), textAlign: TextAlign.center, style: TextStyle(color: p.slate)),
            _next(() => setState(() => _step = _Step.level), label: _q('back')),
          ];
        }
        if (_result != null) {
          final lvl = _result!['level'].toString();
          return [
            _title(p, _q('testTitle')),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: p.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: p.primary, width: 2)),
              child: Column(children: [
                Text(_q('testResult', {'level': _q('level${lvl[0].toUpperCase()}${lvl.substring(1)}')}), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.ink)),
                const SizedBox(height: 4),
                Text(_q('testScore', {'correct': _result!['correct'], 'total': _result!['total']}), style: TextStyle(color: p.slate)),
              ]),
            ),
            _next(() => setState(() {
                  _level = lvl;
                  _step = _Step.goal;
                })),
          ];
        }
        final cur = _questions[_qi];
        final options = List<String>.from((cur['options'] as List).map((e) => e.toString()));
        return [
          _title(p, _q('testTitle'), _q('testSub', {'n': _qi + 1, 'total': _questions.length})),
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
            child: Text(cur['question'].toString(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.ink)),
          ),
          for (final o in options) _Option(p, title: o, onTap: _busy ? null : () => _answer(o)),
          TextButton(onPressed: _busy ? null : () => _answer(null), child: Text(_q('skipQ'))),
        ];
      case _Step.goal:
        return [
          _title(p, _q('goalTitle'), _q('goalSub')),
          for (final n in _goals)
            _Option(p, selected: _goal == n, title: _q('perWeek', {'n': n}), sub: '${_q('goal$n')} · ${_q('perDay', {'n': (n / 7).ceil()})}', onTap: () => setState(() => _goal = n)),
          _next(_finish, label: _q('finish')),
        ];
    }
  }
}

class _Option extends StatelessWidget {
  const _Option(this.p, {required this.title, this.sub, this.icon, this.selected = false, this.onTap});
  final AppPalette p;
  final String title;
  final String? sub;
  final String? icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final border = selected ? p.primary : p.line;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? p.primary.withValues(alpha: 0.08) : p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 2),
          ),
          child: Row(children: [
            if (icon != null) ...[
              Text(icon!, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.ink)),
                if (sub != null) ...[
                  const SizedBox(height: 2),
                  Text(sub!, style: TextStyle(fontSize: 13, color: p.slate)),
                ],
              ]),
            ),
            if (selected) Icon(LucideIcons.check, color: p.primary, size: 20),
          ]),
        ),
      ),
    );
  }
}
