import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/locale_provider.dart';
import '../legal/legal_screen.dart';
import '../../providers/push_provider.dart';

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
  Map<String, dynamic>? _gameSettings;
  String _step = 'grade';
  String? _pendingGrade;
  bool _changingGrade = false;

  @override
  void initState() {
    super.initState();
    _loadGameSettings();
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
              style: FilledButton.styleFrom(
                  backgroundColor: DbColors.of(ctx).danger),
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
    final c = DbColors.of(context);
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final settings = context.watch<AppSettingsProvider>();
    final user = context.watch<AuthProvider>().user;

    if (_loading) {
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(
          title: Text(t.t('settings.title')),
          backgroundColor: c.surface,
          foregroundColor: c.text,
          elevation: 0,
        ),
        body: const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6)),
      );
    }

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(t.t('settings.title')),
        backgroundColor: c.surface,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            children: [
              _section(t.t('settings.notifications'), c, [
                _rowWithAction(
                  c,
                  icon: LucideIcons.bellRing,
                  label: t.t('settings.pushNotifications'),
                  sub: 'Get notified about friend requests, achievements, streak reminders',
                  trailing: FilledButton(
                    onPressed: _enablingPush ? null : _enablePush,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      minimumSize: const Size(0, 36),
                      textStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    child: Text(_enablingPush ? 'Enabling…' : 'Enable'),
                  ),
                ),
              ]),

              _section(t.t('settings.account'), c, [
                _row(c, LucideIcons.userCircle, t.t('settings.username'),
                    user?.username ?? '—'),
                _row(c, LucideIcons.mail, t.t('settings.email'),
                    user?.email ?? '—'),
                _actionRow(c, LucideIcons.lock, t.t('settings.changePassword'),
                    'Change your account password',
                    () => Navigator.pushNamed(context, '/forgot-password')),
              ]),

              _section(t.t('settings.preferences'), c, [
                _toggleRow(
                  c,
                  icon: _soundEnabled
                      ? LucideIcons.volume2
                      : LucideIcons.volumeX,
                  iconColor: _soundEnabled ? c.primary : null,
                  label: t.t('settings.soundEffects'),
                  sub: _soundEnabled ? 'Sound effects enabled' : 'Sound effects disabled',
                  value: _soundEnabled,
                  onChanged: (_) => _toggleSound(),
                ),
                _dailyGoalRow(c),
              ]),

              _section(t.t('settings.language'), c, [
                _rowWithAction(
                  c,
                  icon: LucideIcons.languages,
                  label: t.t('settings.interfaceLanguage'),
                  sub: lang == 'ar' ? 'العربية' : 'English',
                  trailing: DropdownButton<String>(
                    value: lang == 'ar' ? 'ar' : 'en',
                    underline: const SizedBox.shrink(),
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: c.text),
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
                    c,
                    LucideIcons.sparkles,
                    t.t('settings.learningLanguage'),
                    'Not set',
                    () => Navigator.pushNamed(context, '/settings/language')),
              ]),

              _section(t.t('settings.appearance'), c, [
                _themeGrid(c, settings),
              ]),

              _section(lang == 'ar' ? 'المرحلة الدراسية' : 'Study Level', c, [
                _studyLevelHeader(c, lang),
                if (_studyOpen) _studyLevelBody(c, lang),
              ]),

              if (_gameSettings != null && _gameSettings!.isNotEmpty)
                _gameSettingsSection(c),
              _section(t.t('settings.about'), c, [
                _row(c, LucideIcons.info, t.t('settings.about'),
                    'Daybook Mobile v1.0'),
              ]),

              const SizedBox(height: 8),
              _legalSection(c),
              _signOutButton(c),
              const SizedBox(height: 20),
              Center(
                child: Text('Made with ♥ by Erydu.com',
                    style: TextStyle(fontSize: 11, color: c.textMuted)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, DbColors c, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(DbSpace.x1, 0, DbSpace.x1, DbSpace.x2),
            child: Text(
              title.toUpperCase(),
              style: DbType.label.copyWith(color: c.textMuted),
            ),
          ),
          DbCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i < children.length - 1)
                    Divider(height: 1, color: c.border),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(DbColors c, IconData icon, String label, String sub) {
    return DbListRow(title: label, subtitle: sub.isEmpty ? null : sub, leadingIcon: icon);
  }

  Widget _actionRow(DbColors c, IconData icon, String label, String sub,
      VoidCallback onTap) {
    return DbListRow(
      title: label,
      subtitle: sub.isEmpty ? null : sub,
      leadingIcon: icon,
      trailing: Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
      onTap: onTap,
    );
  }

  Widget _rowWithAction(DbColors c,
      {required IconData icon,
      required String label,
      required String sub,
      required Widget trailing}) {
    return DbListRow(
      title: label,
      subtitle: sub.isEmpty ? null : sub,
      leadingIcon: icon,
      trailing: trailing,
    );
  }

  Widget _toggleRow(DbColors c,
      {required IconData icon,
      Color? iconColor,
      required String label,
      required String sub,
      required bool value,
      required ValueChanged<bool> onChanged}) {
    return DbListRow(
      title: label,
      subtitle: sub.isEmpty ? null : sub,
      leadingIcon: icon,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: c.primary,
      ),
    );
  }

  Widget _iconBox(DbColors c, IconData icon, {Color? color}) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: color ?? c.textMuted),
    );
  }

  Widget _dailyGoalRow(DbColors c) {
    const options = [1, 2, 3, 5, 10];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _iconBox(c, LucideIcons.flag),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily goal',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.text)),
                    const SizedBox(height: 2),
                    Text('Lessons to complete each day',
                        style: TextStyle(fontSize: 12, color: c.textMuted)),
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
                        ? c.primary.withValues(alpha: 0.12)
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
                            color: selected ? c.primary : c.border,
                            width: 2,
                          ),
                        ),
                        child: Text('$n',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: selected ? c.primary : c.textMuted,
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
                  backgroundColor: c.primary,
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

  Widget _themeGrid(DbColors c, AppSettingsProvider settings) {
    final items = [
      (id: ThemeMode.light, icon: LucideIcons.sun, label: 'Light'),
      (id: ThemeMode.dark, icon: LucideIcons.moon, label: 'Dark'),
      (id: ThemeMode.system, icon: LucideIcons.monitor, label: 'System'),
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Theme',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: c.text)),
          const SizedBox(height: 12),
          Row(
            children: items.map((it) {
              final selected = settings.themeMode == it.id;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: it == items.last ? 0 : 8),
                  child: Material(
                    color: selected
                        ? c.primary.withValues(alpha: 0.12)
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
                            color: selected ? c.primary : c.border,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(it.icon,
                                size: 18,
                                color: selected ? c.primary : c.textMuted),
                            const SizedBox(height: 6),
                            Text(it.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? c.primary : c.textMuted,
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

  Widget _studyLevelHeader(DbColors c, String lang) {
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
              _iconBox(c, LucideIcons.graduationCap, color: c.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lang == 'ar' ? 'المرحلة الحالية' : 'Current level',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.text)),
                    const SizedBox(height: 2),
                    Text(sub, style: TextStyle(fontSize: 12, color: c.textMuted)),
                  ],
                ),
              ),
              AnimatedRotation(
                turns: _studyOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(LucideIcons.chevronDown,
                    size: 20, color: c.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _studyLevelBody(DbColors c, String lang) {
    if (_step == 'branch') {
      final branches = _branchesByGrade[_pendingGrade] ?? [];
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        color: c.bg.withValues(alpha: 0.5),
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
                    Icon(LucideIcons.chevronLeft, size: 16, color: c.textMuted),
                    const SizedBox(width: 6),
                    Text(lang == 'ar' ? 'رجوع' : 'Back',
                        style: TextStyle(fontSize: 12, color: c.textMuted)),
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
                                color: c.text)),
                      ),
                      Icon(LucideIcons.chevronRight, size: 16, color: c.textMuted),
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
      color: c.bg.withValues(alpha: 0.5),
      child: _grades.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                    lang == 'ar' ? 'لا توجد مراحل متاحة' : 'No levels available',
                    style: TextStyle(fontSize: 12, color: c.textMuted)),
              ),
            )
          : Column(
              children: [
                for (final g in _grades)
                  _gradeRow(c, lang, g),
              ],
            ),
    );
  }

  Widget _gradeRow(DbColors c, String lang, Map<String, dynamic> g) {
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
            isCurrent ? c.primary.withValues(alpha: 0.08) : Colors.transparent,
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
                          color: isCurrent ? c.primary : c.text)),
                  if (hasBranch)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: c.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        lang == 'ar' ? 'فرع' : 'BRANCH',
                        style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w700,
                            color: c.primary),
                      ),
                    ),
                  if (isCurrent)
                    Text(
                      lang == 'ar' ? 'الحالية' : 'CURRENT',
                      style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                          color: c.primary),
                    ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 16, color: c.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _signOutButton(DbColors c) {
    return DbCard(
      padding: EdgeInsets.zero,
      onTap: _logout,
      child: DbListRow(
        title: 'Sign out',
        subtitle: 'You will be returned to the login page',
        leadingIcon: LucideIcons.logOut,
      ),
    );
  }

  Widget _legalSection(DbColors c) {
    return _section('Legal', c, [
      _actionRow(
        c,
        LucideIcons.shieldCheck,
        'Privacy Policy',
        'How we handle your data',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LegalScreen(slug: 'privacy')),
        ),
      ),
      _actionRow(
        c,
        LucideIcons.fileText,
        'Terms of Service',
        'Rules for using Daybook',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LegalScreen(slug: 'terms')),
        ),
      ),
      _actionRow(
        c,
        LucideIcons.cookie,
        'Cookie Policy',
        'How we use cookies',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LegalScreen(slug: 'cookies')),
        ),
      ),
    ]);
  }

  Future<void> _loadGameSettings() async {
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/settings/game');
      if (!mounted) return;
      final data = res.data;
      setState(() {
        _gameSettings =
            data is Map ? Map<String, dynamic>.from(data) : null;
      });
    } catch (_) {}
  }

  Widget _gameSettingsSection(DbColors c) {
    final entries = _gameSettings!.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return _section('Game Rules', c, [
      for (final e in entries)
        _row(c, LucideIcons.gamepad2, _prettifyKey(e.key),
            e.value.toString()),
    ]);
  }

  String _prettifyKey(String key) {
    return key
        .split('_')
        .map((s) => s.isEmpty ? '' : s[0].toUpperCase() + s.substring(1))
        .join(' ');
  }
}
