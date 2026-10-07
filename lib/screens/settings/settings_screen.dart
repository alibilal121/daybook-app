import '../../providers/auto_steps_provider.dart';
import 'package:flutter/material.dart';
import '../../widgets/learning/weekly_goal_card.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../core/audio/sound_service.dart';
import '../../core/auth/auth_provider.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/learning_provider.dart';
import '../../providers/locale_provider.dart';
import '../../core/i18n/l10n.dart';
import '../legal/legal_screen.dart';
import '../../providers/push_provider.dart';
import '../../widgets/account/delete_account_modal.dart';
import '../../widgets/daybook_ui/daybook_ui.dart' show dayTr;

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
  String _whoCanMessage = 'everyone';
  String _whoCanSearch = 'everyone';
  bool _showInSearch = true;
  String _showStats = 'everyone';
  bool _showOnlineStatus = true;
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
      _whoCanMessage = (s['privacy_who_can_message'] as String?) ?? 'everyone';
      _whoCanSearch = (s['privacy_who_can_search'] as String?) ?? 'everyone';
      _showInSearch = (s['privacy_show_in_search'] as bool?) ?? true;
      _showStats = (s['privacy_who_can_see_stats'] as String?) ?? 'everyone';
      _showOnlineStatus = (s['privacy_show_online_status'] as bool?) ?? true;
      // SoundService is the actual gate every sfx() call in the app checks
      // before playing. It has its own local-only persisted flag, separate
      // from this server-backed setting, so without this sync a user could
      // see "Sound effects disabled" here while the app keeps playing sound
      // effects everywhere else (or vice versa after a fresh install/login
      // on a new device where the two flags start out of step).
      SoundService.instance.setEnabled(_soundEnabled);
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
    // Apply immediately so the switch's effect is actually audible right
    // away, instead of only updating a server value nothing else reads.
    SoundService.instance.setEnabled(next);
    try {
      final api = context.read<ApiClient>();
      await api.post('/settings', data: {'key': 'sound', 'value': next});
    } catch (_) {
      if (mounted) setState(() => _soundEnabled = !next);
      SoundService.instance.setEnabled(!next);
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
      _snack(context.t('auto.daily_goal_saved'));
    } catch (_) {
      if (mounted) _snack(context.t('auto.failed_to_save'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _enablePush() async {
    setState(() => _enablingPush = true);
    try {
      final push = context.read<PushProvider>();
      await push.registerDevice();
      if (mounted) _snack(context.t('auto.notifications_enabled'));
    } catch (_) {
      if (mounted) _snack(context.t('auto.failed_to_enable_notifications'));
    } finally {
      if (mounted) setState(() => _enablingPush = false);
    }
  }

  Future<void> _submitEnroll(String gradeId, String? branchId) async {
    setState(() => _changingGrade = true);
    try {
      final api = context.read<ApiClient>();
      final lang = context.read<LocaleProvider>().locale.languageCode;
      await api.post('/school/me/enroll', data: {
        'grade_id': gradeId,
        if (branchId != null) 'branch_id': branchId
      });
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
      _snack(
          lang == 'ar' ? 'تم تحديث المرحلة الدراسية' : 'Study level updated');
    } catch (_) {
      if (mounted) _snack(context.t('auto.failed_to_change_level'));
    } finally {
      if (mounted) setState(() => _changingGrade = false);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('profile.signOutConfirm')),
        content:
            Text(context.t('auto.you_will_be_returned_to_the_login_page_2')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.t('common.cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                  backgroundColor: DbColors.of(ctx).danger),
              child: Text(context.t('nav.signout'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      context.read<AuthProvider>().logout();
    } catch (_) {}
    // Don't push a bare '/login' route — that removes the root AuthGate
    // from the tree entirely, so a later successful login has nothing left
    // listening to AuthProvider and never navigates anywhere (fixed forward
    // this way once already for the register-screen link; same root cause).
    // Pop to the root instead — the AuthGate is already showing LoginScreen
    // reactively since logout() fired notifyListeners() above.
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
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
    final push = context.watch<PushProvider>();

    if (_loading) {
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(
          title: Text(t.t('settings.title')),
          backgroundColor: c.surface,
          foregroundColor: c.text,
          elevation: 0,
        ),
        body: const Padding(
            padding: EdgeInsets.all(DbSpace.x5),
            child: DbListSkeleton(rows: 6)),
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
                  sub: context.t(
                      'auto.get_notified_about_friend_requests_achievements_streak_remin'),
                  trailing: push.registered
                      // Registration already happens automatically on
                      // launch (see app.dart), so by the time someone
                      // opens Settings this is usually already on. The
                      // button used to always say "Enable" regardless,
                      // which looked like nothing had happened yet.
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: c.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.check,
                                  size: 14, color: c.primary),
                              const SizedBox(width: 4),
                              Text(context.t('auto.enabled'),
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: c.primary)),
                            ],
                          ),
                        )
                      : FilledButton(
                          onPressed: (_enablingPush || push.loading)
                              ? null
                              : _enablePush,
                          style: FilledButton.styleFrom(
                            backgroundColor: c.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            minimumSize: const Size(0, 36),
                            textStyle: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          child: Text((_enablingPush || push.loading)
                              ? context.t('settings.enabling')
                              : context.t('settings.enable')),
                        ),
                ),
              ]),
              _section(t.t('settings.account'), c, [
                _row(c, LucideIcons.userCircle, t.t('settings.username'),
                    user?.username ?? '—'),
                _row(c, LucideIcons.mail, t.t('settings.email'),
                    user?.email ?? '—'),
                _actionRow(
                    c,
                    LucideIcons.lock,
                    t.t('settings.changePassword'),
                    context.t('auto.change_your_account_password'),
                    () => Navigator.pushNamed(context, '/forgot-password')),
                _actionRow(
                    c,
                    LucideIcons.shieldCheck,
                    dayTr(context, 'profile.twoFactor', 'Two-factor auth'),
                    dayTr(context, 'profile.twoFactorSub', 'Extra security'),
                    () => Navigator.pushNamed(context, '/profile/security')),
                _actionRow(
                    c,
                    LucideIcons.smartphone,
                    context.t('profile.phoneNumber'),
                    context.t('auto.verify_phone'),
                    () => Navigator.pushNamed(context, '/profile/phone')),
              ]),
              _section(t.t('settings.preferences'), c, [
                _toggleRow(
                  c,
                  icon:
                      _soundEnabled ? LucideIcons.volume2 : LucideIcons.volumeX,
                  iconColor: _soundEnabled ? c.primary : null,
                  label: t.t('settings.soundEffects'),
                  sub: _soundEnabled
                      ? 'Sound effects enabled'
                      : 'Sound effects disabled',
                  value: _soundEnabled,
                  onChanged: (_) => _toggleSound(),
                ),
                if (context.read<AutoStepsProvider>().supported)
                  _autoStepsRow(c, lang == 'ar'),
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
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.text),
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
                    _learningLangLabel(context),
                    // Was wrongly pointed at '/settings/language' (the
                    // interface-language screen, same destination as the
                    // "Interface language" row above). The language you're
                    // *learning* is chosen on the course picker.
                    () => Navigator.pushNamed(context, '/courses-picker')),
              ]),
              _section(t.t('settings.appearance'), c, [
                _themeGrid(c, settings),
                _rowWithAction(
                  c,
                  icon: LucideIcons.clock,
                  label: 'Time format',
                  sub: 'How message times are displayed',
                  trailing: DropdownButton<String>(
                    value: settings.timeFormat,
                    underline: const SizedBox.shrink(),
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.text),
                    items: const [
                      DropdownMenuItem(value: '24h', child: Text('24-hour')),
                      DropdownMenuItem(value: '12h', child: Text('12-hour')),
                    ],
                    onChanged: (v) {
                      if (v != null) settings.setTimeFormat(v);
                    },
                  ),
                ),
              ]),
              _section(context.t('setup.weeklyGoalLabel') == 'setup.weeklyGoalLabel' ? (lang == 'ar' ? 'هدف الكلمات الأسبوعي' : 'Weekly word goal') : context.t('setup.weeklyGoalLabel'), c, const [
                WeeklyGoalCard(editable: true),
              ]),
              _privacySection(c),
              _section(lang == 'ar' ? 'المرحلة الدراسية' : 'Study Level', c, [
                _studyLevelHeader(c, lang),
                if (_studyOpen) _studyLevelBody(c, lang),
              ]),
              _section(t.t('settings.about'), c, [
                _row(c, LucideIcons.info, t.t('settings.about'),
                    'Daybook Mobile v1.0'),
              ]),
              const SizedBox(height: 8),
              _legalSection(c),
              _dangerZone(c),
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

  Future<void> _savePrivacy(String key, dynamic value) async {
    final api = context.read<ApiClient>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await api.post('/settings', data: {'key': key, 'value': value});
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Widget _privacySection(DbColors c) {
    return _section(context.t('settings.privacy'), c, [
      _rowWithAction(
        c,
        icon: LucideIcons.messageCircle,
        label: context.t('settings.whoCanMessage'),
        sub: context.t('settings.whoCanMessageSub'),
        trailing: _privacyDropdown(
          c,
          value: _whoCanMessage,
          onChange: (v) {
            setState(() => _whoCanMessage = v);
            _savePrivacy('privacy_who_can_message', v);
          },
        ),
      ),
      _rowWithAction(
        c,
        icon: LucideIcons.search,
        label: context.t('settings.whoCanSearch'),
        sub: context.t('settings.whoCanSearchSub'),
        trailing: _privacyDropdown(
          c,
          value: _whoCanSearch,
          onChange: (v) {
            setState(() => _whoCanSearch = v);
            _savePrivacy('privacy_who_can_search', v);
          },
        ),
      ),
      _toggleRow(
        c,
        icon: LucideIcons.eye,
        label: context.t('settings.showInSearch'),
        sub: context.t('settings.showInSearchSub'),
        value: _showInSearch,
        onChanged: (v) {
          setState(() => _showInSearch = v);
          _savePrivacy('privacy_show_in_search', v);
        },
      ),
      _toggleRow(
        c,
        icon: LucideIcons.circleDot,
        label: 'Show online status',
        sub: 'Let others see when you\'re online and your last seen time',
        value: _showOnlineStatus,
        onChanged: (v) {
          setState(() => _showOnlineStatus = v);
          _savePrivacy('privacy_show_online_status', v);
        },
      ),
      _rowWithAction(
        c,
        icon: LucideIcons.barChart2,
        label: context.t('settings.whoCanSeeStats'),
        sub: context.t('settings.whoCanSeeStatsSub'),
        trailing: _privacyDropdown(
          c,
          value: _showStats,
          onChange: (v) {
            setState(() => _showStats = v);
            _savePrivacy('privacy_who_can_see_stats', v);
          },
        ),
      ),
    ]);
  }

  Widget _privacyDropdown(DbColors c,
      {required String value, required ValueChanged<String> onChange}) {
    return DropdownButton<String>(
      value: value,
      underline: const SizedBox.shrink(),
      style:
          TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text),
      items: [
        DropdownMenuItem(
            value: 'everyone', child: Text(context.t('settings.everyone'))),
        DropdownMenuItem(
            value: 'friends', child: Text(context.t('auto.friends'))),
        DropdownMenuItem(
            value: 'nobody', child: Text(context.t('settings.nobody'))),
      ],
      onChanged: (v) {
        if (v != null) onChange(v);
      },
    );
  }

  Widget _section(String title, DbColors c, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                DbSpace.x1, 0, DbSpace.x1, DbSpace.x2),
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
    return DbListRow(
        title: label, subtitle: sub.isEmpty ? null : sub, leadingIcon: icon);
  }

  Widget _actionRow(
      DbColors c, IconData icon, String label, String sub, VoidCallback onTap) {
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
                    Text(context.t('settings.dailyGoal'),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.text)),
                    const SizedBox(height: 2),
                    Text(context.t('auto.lessons_to_complete_each_day'),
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
                child: Text(
                    _saving
                        ? context.t('settings.saving')
                        : context.t('settings.saveGoal'),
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
      (
        id: ThemeMode.light,
        icon: LucideIcons.sun,
        label: context.t('settings.themeLight')
      ),
      (
        id: ThemeMode.dark,
        icon: LucideIcons.moon,
        label: context.t('settings.themeDark')
      ),
      (
        id: ThemeMode.system,
        icon: LucideIcons.monitor,
        label: context.t('settings.themeSystem')
      ),
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.t('auto.theme'),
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

  /// The language the learner chose in the course picker (persisted by
  /// LearningProvider), shown in the user's interface language.
  String _learningLangLabel(BuildContext context) {
    final lang = context.watch<LearningProvider>().learningLang;
    if (lang == null || lang.isEmpty) return context.t('settings.notSet');
    final ar = context.read<LocaleProvider>().locale.languageCode == 'ar';
    if (!ar) return lang;
    const names = {
      'english': 'الإنجليزية',
      'chinese': 'الصينية',
      'spanish': 'الإسبانية',
      'french': 'الفرنسية',
      'german': 'الألمانية',
      'arabic': 'العربية',
      'turkish': 'التركية',
      'italian': 'الإيطالية',
      'russian': 'الروسية',
      'japanese': 'اليابانية',
      'korean': 'الكورية',
    };
    return names[lang.toLowerCase()] ?? lang;
  }

  /// On/off switch for counting steps automatically (Today + Body tabs).
  Widget _autoStepsRow(DbColors c, bool ar) {
    final p = context.watch<AutoStepsProvider>();
    final sub = p.denied
        ? (ar
            ? 'الإذن مرفوض — فعّل «الحركة» من إعدادات الهاتف'
            : 'Permission denied — allow Motion in your phone Settings')
        : p.enabled
            ? (ar
                ? 'يستخدم حساس الحركة في هاتفك'
                : "Uses your phone's motion sensor")
            : (ar
                ? 'متوقف — أدخل الخطوات يدويًا'
                : 'Off — enter your steps by hand');
    return _toggleRow(
      c,
      icon: LucideIcons.footprints,
      iconColor: p.enabled ? c.primary : null,
      label: ar ? 'عدّ الخطوات تلقائيًا' : 'Count steps automatically',
      sub: sub,
      value: p.enabled,
      onChanged: (v) => p.setEnabled(v),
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
        ? (lang == 'ar'
            ? 'غير محدد — اضغط للاختيار'
            : 'Not set — tap to choose')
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
                    Text(sub,
                        style: TextStyle(fontSize: 12, color: c.textMuted)),
                  ],
                ),
              ),
              AnimatedRotation(
                turns: _studyOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child:
                    Icon(LucideIcons.chevronDown, size: 20, color: c.textMuted),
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
                    Text(context.t('common.back'),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                      Icon(LucideIcons.chevronRight,
                          size: 16, color: c.textMuted),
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
                    lang == 'ar'
                        ? 'لا توجد مراحل متاحة'
                        : 'No levels available',
                    style: TextStyle(fontSize: 12, color: c.textMuted)),
              ),
            )
          : Column(
              children: [
                for (final g in _grades) _gradeRow(c, lang, g),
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

  Widget _dangerZone(DbColors c) {
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final user = context.watch<AuthProvider>().user;
    final scheduledAt = user?.deletionScheduledAt;

    return DbCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.alertTriangle, size: 18, color: c.primary),
                const SizedBox(width: 8),
                Text(
                  isAr ? 'منطقة الخطر' : 'Danger zone',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              scheduledAt == null
                  ? (isAr
                      ? 'حذف حسابك وجميع بياناتك نهائيًا. لديك 30 يومًا للتراجع.'
                      : 'Permanently delete your account and all your data. You have 30 days to change your mind.')
                  : (isAr
                      ? 'سيتم حذف حسابك في ${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}.'
                      : 'Your account is scheduled for deletion on ${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}.'),
              style: TextStyle(fontSize: 12, color: c.textMuted, height: 1.4),
            ),
            const SizedBox(height: 12),
            if (scheduledAt == null)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => DeleteAccountModal(
                        onSuccess: () {
                          context.read<AuthProvider>().logout();
                          Navigator.of(context).popUntil((r) => r.isFirst);
                        },
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: c.danger,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(LucideIcons.trash2, size: 16),
                  label: Text(
                    isAr ? 'حذف حسابي' : 'Delete my account',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final api = context.read<ApiClient>();
                    final auth = context.read<AuthProvider>();
                    try {
                      await api.post('/users/me/cancel-delete');
                      final u = auth.user;
                      if (u != null) {
                        await auth.updateUser(u.copyWith(clearDeletion: true));
                      }
                    } catch (_) {}
                  },
                  icon: const Icon(LucideIcons.check, size: 16),
                  label: Text(isAr ? 'إلغاء الحذف' : 'Cancel deletion'),
                ),
              ),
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
        title: context.t('nav.signout'),
        subtitle: context.t('auto.you_will_be_returned_to_the_login_page'),
        leadingIcon: LucideIcons.logOut,
      ),
    );
  }

  Widget _legalSection(DbColors c) {
    return _section(context.t('sidebar.legal'), c, [
      _actionRow(
        c,
        LucideIcons.shieldCheck,
        context.t('legal.privacy'),
        'How we handle your data',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LegalScreen(slug: 'privacy')),
        ),
      ),
      _actionRow(
        c,
        LucideIcons.fileText,
        context.t('legal.terms'),
        'Rules for using Daybook',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LegalScreen(slug: 'terms')),
        ),
      ),
      _actionRow(
        c,
        LucideIcons.cookie,
        context.t('legal.cookies'),
        'How we use cookies',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LegalScreen(slug: 'cookies')),
        ),
      ),
    ]);
  }
}
