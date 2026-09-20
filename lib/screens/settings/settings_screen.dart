import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/push_provider.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _soundEnabled = true;
  int _dailyGoal = 3;
  int _dailyGoalInput = 3;
  bool _loading = true;
  bool _saving = false;
  bool _enablingPush = false;

  List<Map<String, dynamic>> _grades = [];
  Map<String, dynamic>? _currentGrade;
  Map<String, dynamic>? _currentBranch;
  final Map<String, List<Map<String, dynamic>>> _branchesByGrade = {};
  bool _studyOpen = false;
  String _step = 'grade';
  String? _pendingGrade;
  bool _changingGrade = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  Future<void> _loadAll() async {
    final api = context.read<ApiClient>();
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final r = await api.get('/settings');
      final s = r.data is Map ? Map<String, dynamic>.from(r.data) : {};
      _soundEnabled = s['sound'] != false;
      _dailyGoal = ((s['daily_goal'] as num?)?.toInt() ?? 3);
      _dailyGoalInput = _dailyGoal;
    } catch (_) {}

    try {
      final gRes = await api.get('/school/grades?lang=$lang');
      _grades = (gRes.data as List).cast<Map<String, dynamic>>();
    } catch (_) {}

    try {
      final cRes = await api.get('/school/me/curriculum');
      if (cRes.data is Map) {
        final c = Map<String, dynamic>.from(cRes.data as Map);
        final gid = c['grade_id']?.toString();
        if (gid != null) {
          _currentGrade = _grades.firstWhere(
            (g) => g['id']?.toString() == gid,
            orElse: () => {'id': gid, 'name_ar': gid, 'name_en': gid},
          );
        }
      }
    } catch (_) {}

    try {
      final bRes = await api.get('/school/branches?lang=$lang');
      for (final b in (bRes.data as List)) {
        final m = Map<String, dynamic>.from(b as Map);
        final gid = m['grade_id']?.toString();
        if (gid == null) continue;
        _branchesByGrade.putIfAbsent(gid, () => []).add(m);
      }
    } catch (_) {}

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleSound() async {
    final next = !_soundEnabled;
    setState(() => _soundEnabled = next);
    try {
      final api = context.read<ApiClient>();
      await api.post('/settings', data: {'key': 'sound', 'value': next});
    } catch (_) {
      if (mounted) setState(() => _soundEnabled = !next);
    }
  }

  Future<void> _saveDailyGoal() async {
    final goal = _dailyGoalInput.clamp(1, 20);
    setState(() => _saving = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/settings', data: {'key': 'daily_goal', 'value': goal});
      if (!mounted) return;
      setState(() {
        _dailyGoal = goal;
        _dailyGoalInput = goal;
      });
      _snack('Daily goal saved');
    } catch (_) {
      if (mounted) _snack('Failed to save');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _enablePush() async {
    setState(() => _enablingPush = true);
    try {
      final push = context.read<PushProvider>();
      await push.registerDevice();
      if (mounted) _snack('Notifications enabled');
    } catch (_) {
      if (mounted) _snack('Failed to enable notifications');
    } finally {
      if (mounted) setState(() => _enablingPush = false);
    }
  }

  Future<void> _submitEnroll(String gradeId, String? branchId) async {
    setState(() => _changingGrade = true);
    try {
      final api = context.read<ApiClient>();
      final lang = context.read<LocaleProvider>().locale.languageCode;
      await api.post('/school/me/enroll',
          data: {'grade_id': gradeId, if (branchId != null) 'branch_id': branchId});
      final gr = _grades.firstWhere(
        (g) => g['id']?.toString() == gradeId,
        orElse: () => {'id': gradeId, 'name_ar': gradeId, 'name_en': gradeId},
      );
      setState(() {
        _currentGrade = gr;
        if (branchId != null) {
          final allBranches = _branchesByGrade.values.expand((x) => x).toList();
          _currentBranch = allBranches.firstWhere(
            (b) => b['id']?.toString() == branchId,
            orElse: () => {},
          );
        } else {
          _currentBranch = null;
        }
        _studyOpen = false;
      });
      _snack(lang == 'ar' ? 'تم تحديث المرحلة الدراسية' : 'Study level updated');
    } catch (_) {
      if (mounted) _snack('Failed to change level');
    } finally {
      if (mounted) setState(() => _changingGrade = false);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out of Daybook?'),
        content: const Text('You will be returned to the login page.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
              child: const Text('Sign out')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      context.read<AuthProvider>().logout();
    } catch (_) {}
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final settings = context.watch<AppSettingsProvider>();
    final user = context.watch<AuthProvider>().user;

    if (_loading) {
      return Scaffold(
        backgroundColor: p.paper,
        appBar: AppBar(
          title: Text(t.t('settings.title')),
          backgroundColor: p.surface,
          foregroundColor: p.ink,
          elevation: 0,
        ),
        body: const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6)),
      );
    }

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        title: Text(t.t('settings.title')),
        backgroundColor: p.surface,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            children: [
              _section(t.t('settings.notifications'), p, [
                _rowWithAction(
                  p,
                  icon: Icons.notifications_active_outlined,
                  label: t.t('settings.pushNotifications'),
                  sub: 'Get notified about friend requests, achievements, streak reminders',
                  trailing: FilledButton(
                    onPressed: _enablingPush ? null : _enablePush,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      minimumSize: const Size(0, 36),
                      textStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    child: Text(_enablingPush ? 'Enabling…' : 'Enable'),
                  ),
                ),
              ]),

              _section(t.t('settings.account'), p, [
                _row(p, Icons.person_outline, t.t('settings.username'),
                    user?.username ?? '—'),
                _row(p, Icons.mail_outline, t.t('settings.email'),
                    user?.email ?? '—'),
                _actionRow(p, Icons.lock_outline, t.t('settings.changePassword'),
                    'Change your account password',
                    () => Navigator.pushNamed(context, '/forgot-password')),
              ]),

              _section(t.t('settings.preferences'), p, [
                _toggleRow(
                  p,
                  icon: _soundEnabled
                      ? Icons.volume_up_outlined
                      : Icons.volume_off_outlined,
                  iconColor: _soundEnabled ? p.primary : null,
                  label: t.t('settings.soundEffects'),
                  sub: _soundEnabled ? 'Sound effects enabled' : 'Sound effects disabled',
                  value: _soundEnabled,
                  onChanged: (_) => _toggleSound(),
                ),
                _dailyGoalRow(p),
              ]),

              _section(t.t('settings.language'), p, [
                _rowWithAction(
                  p,
                  icon: Icons.language_outlined,
                  label: t.t('settings.interfaceLanguage'),
                  sub: lang == 'ar' ? 'العربية' : 'English',
                  trailing: DropdownButton<String>(
                    value: lang == 'ar' ? 'ar' : 'en',
                    underline: const SizedBox.shrink(),
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'ar', child: Text('العربية')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        context.read<LocaleProvider>().setLanguage(v);
                      }
                    },
                  ),
                ),
                _actionRow(
                    p,
                    Icons.auto_awesome_outlined,
                    t.t('settings.learningLanguage'),
                    'Not set',
                    () => Navigator.pushNamed(context, '/settings/language')),
              ]),

              _section(t.t('settings.appearance'), p, [
                _themeGrid(p, settings),
              ]),

              _section(lang == 'ar' ? 'المرحلة الدراسية' : 'Study Level', p, [
                _studyLevelHeader(p, lang),
                if (_studyOpen) _studyLevelBody(p, lang),
              ]),

              _section(t.t('settings.about'), p, [
                _row(p, Icons.info_outline, t.t('settings.about'),
                    'Daybook Mobile v1.0'),
              ]),

              const SizedBox(height: 8),
              _signOutButton(p),
              const SizedBox(height: 20),
              Center(
                child: Text('Made with ♥ by Erydu.com',
                    style: TextStyle(fontSize: 11, color: p.slate)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, AppPalette p, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
                color: p.slate,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i < children.length - 1)
                    Divider(height: 1, color: p.line),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(AppPalette p, IconData icon, String label, String sub) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _iconBox(p, icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.ink)),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.slate)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionRow(AppPalette p, IconData icon, String label, String sub,
      VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _iconBox(p, icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.ink)),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.slate)),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.slate),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rowWithAction(AppPalette p,
      {required IconData icon,
      required String label,
      required String sub,
      required Widget trailing}) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _iconBox(p, icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.ink)),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.slate)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }

  Widget _toggleRow(AppPalette p,
      {required IconData icon,
      Color? iconColor,
      required String label,
      required String sub,
      required bool value,
      required ValueChanged<bool> onChanged}) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _iconBox(p, icon, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.ink)),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub, style: TextStyle(fontSize: 12, color: p.slate)),
                ],
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: p.primary,
          ),
        ],
      ),
    );
  }

  Widget _iconBox(AppPalette p, IconData icon, {Color? color}) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: color ?? p.slate),
    );
  }

  Widget _dailyGoalRow(AppPalette p) {
    const options = [1, 2, 3, 5, 10];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _iconBox(p, Icons.flag_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily goal',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.ink)),
                    const SizedBox(height: 2),
                    Text('Lessons to complete each day',
                        style: TextStyle(fontSize: 12, color: p.slate)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: options.map((n) {
              final selected = _dailyGoalInput == n;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: n == options.last ? 0 : 8),
                  child: Material(
                    color: selected
                        ? p.primary.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _dailyGoalInput = n),
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? p.primary : p.line,
                            width: 2,
                          ),
                        ),
                        child: Text('$n',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: selected ? p.primary : p.slate,
                            )),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (_dailyGoalInput != _dailyGoal) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: FilledButton(
                onPressed: _saving ? null : _saveDailyGoal,
                style: FilledButton.styleFrom(
                  backgroundColor: p.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(_saving ? 'Saving…' : 'Save goal',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _themeGrid(AppPalette p, AppSettingsProvider settings) {
    final items = [
      (id: ThemeMode.light, icon: Icons.wb_sunny_outlined, label: 'Light'),
      (id: ThemeMode.dark, icon: Icons.dark_mode_outlined, label: 'Dark'),
      (id: ThemeMode.system, icon: Icons.desktop_windows_outlined, label: 'System'),
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Theme',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: p.ink)),
          const SizedBox(height: 12),
          Row(
            children: items.map((it) {
              final selected = settings.themeMode == it.id;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: it == items.last ? 0 : 8),
                  child: Material(
                    color: selected
                        ? p.primary.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => settings.setThemeMode(it.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? p.primary : p.line,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(it.icon,
                                size: 18,
                                color: selected ? p.primary : p.slate),
                            const SizedBox(height: 6),
                            Text(it.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? p.primary : p.slate,
                                )),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _studyLevelHeader(AppPalette p, String lang) {
    final gradeName = _currentGrade == null
        ? null
        : (lang == 'ar'
            ? (_currentGrade!['name_ar'] ?? _currentGrade!['name_en'])
            : (_currentGrade!['name_en'] ?? _currentGrade!['name_ar']));
    final branchName = _currentBranch == null
        ? null
        : (lang == 'ar'
            ? (_currentBranch!['name_ar'] ?? _currentBranch!['name_en'])
            : (_currentBranch!['name_en'] ?? _currentBranch!['name_ar']));
    final sub = _currentGrade == null
        ? (lang == 'ar' ? 'غير محدد — اضغط للاختيار' : 'Not set — tap to choose')
        : [gradeName, branchName]
            .where((x) => x != null && '$x'.isNotEmpty)
            .join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() {
          if (_studyOpen && _step == 'grade') {
            _studyOpen = false;
          } else {
            _studyOpen = true;
            _step = 'grade';
            _pendingGrade = null;
          }
        }),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _iconBox(p, Icons.school_outlined, color: p.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lang == 'ar' ? 'المرحلة الحالية' : 'Current level',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.ink)),
                    const SizedBox(height: 2),
                    Text(sub, style: TextStyle(fontSize: 12, color: p.slate)),
                  ],
                ),
              ),
              AnimatedRotation(
                turns: _studyOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.keyboard_arrow_down,
                    size: 20, color: p.slate),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _studyLevelBody(AppPalette p, String lang) {
    if (_step == 'branch') {
      final branches = _branchesByGrade[_pendingGrade] ?? [];
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        color: p.paper.withValues(alpha: 0.5),
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() {
                _step = 'grade';
                _pendingGrade = null;
              }),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  children: [
                    Icon(Icons.chevron_left, size: 16, color: p.slate),
                    const SizedBox(width: 6),
                    Text(lang == 'ar' ? 'رجوع' : 'Back',
                        style: TextStyle(fontSize: 12, color: p.slate)),
                  ],
                ),
              ),
            ),
            for (final b in branches)
              InkWell(
                onTap: _changingGrade
                    ? null
                    : () => _submitEnroll(_pendingGrade!, b['id'].toString()),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                            '${lang == 'ar' ? (b['name_ar'] ?? b['name_en']) : (b['name_en'] ?? b['name_ar'])}',
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: p.ink)),
                      ),
                      Icon(Icons.chevron_right, size: 16, color: p.slate),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      color: p.paper.withValues(alpha: 0.5),
      child: _grades.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                    lang == 'ar' ? 'لا توجد مراحل متاحة' : 'No levels available',
                    style: TextStyle(fontSize: 12, color: p.slate)),
              ),
            )
          : Column(
              children: [
                for (final g in _grades)
                  _gradeRow(p, lang, g),
              ],
            ),
    );
  }

  Widget _gradeRow(AppPalette p, String lang, Map<String, dynamic> g) {
    final id = g['id'].toString();
    final isCurrent = _currentGrade?['id']?.toString() == id;
    final hasBranch = (_branchesByGrade[id] ?? []).isNotEmpty;
    final name = lang == 'ar'
        ? (g['name_ar'] ?? g['name_en'])
        : (g['name_en'] ?? g['name_ar']);

    return InkWell(
      onTap: _changingGrade
          ? null
          : () {
              if (hasBranch && !isCurrent) {
                setState(() {
                  _pendingGrade = id;
                  _step = 'branch';
                });
              } else if (isCurrent) {
                setState(() => _studyOpen = false);
              } else {
                _submitEnroll(id, null);
              }
            },
      child: Container(
        color:
            isCurrent ? p.primary.withValues(alpha: 0.08) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('$name',
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w600,
                          color: isCurrent ? p.primary : p.ink)),
                  if (hasBranch)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        lang == 'ar' ? 'فرع' : 'BRANCH',
                        style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w700,
                            color: p.primary),
                      ),
                    ),
                  if (isCurrent)
                    Text(
                      lang == 'ar' ? 'الحالية' : 'CURRENT',
                      style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                          color: p.primary),
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 16, color: p.slate),
          ],
        ),
      ),
    );
  }

  Widget _signOutButton(AppPalette p) {
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _logout,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Icon(Icons.logout, size: 20, color: p.slate),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sign out',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.ink)),
                    Text('You will be returned to the login page',
                        style: TextStyle(fontSize: 12, color: p.slate)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
