import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final t = context.watch<LocaleProvider>().strings;
    final settings = context.watch<AppSettingsProvider>();

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(title: Text(t.t('settings.title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _SectionHeader(label: t.t('settings.account')),
          _Tile(
            icon: Icons.person_outline,
            label: t.t('settings.profile'),
            sub: t.t('settings.profileSub'),
            palette: p,
            onTap: () => Navigator.pushNamed(context, '/profile'),
          ),
          _Tile(
            icon: Icons.lock_outline,
            label: t.t('settings.twoFactor'),
            sub: t.t('settings.twoFactorSub'),
            palette: p,
            onTap: () => Navigator.pushNamed(context, '/profile/security'),
          ),
          _Tile(
            icon: Icons.phone_iphone_outlined,
            label: t.t('settings.phoneVerify'),
            sub: t.t('settings.phoneVerifySub'),
            palette: p,
            onTap: () => Navigator.pushNamed(context, '/profile/phone'),
          ),

          _SectionHeader(label: t.t('settings.preferences')),
          _Tile(
            icon: Icons.language_outlined,
            label: t.t('settings.language'),
            sub: context.watch<LocaleProvider>().current.name,
            palette: p,
            onTap: () => Navigator.pushNamed(context, '/settings/language'),
          ),
          _Tile(
            icon: Icons.palette_outlined,
            label: t.t('settings.theme'),
            sub: _themeLabel(settings.themeMode, t),
            palette: p,
            onTap: () => _themeSheet(context, settings),
          ),
          _Tile(
            icon: Icons.flag_outlined,
            label: t.t('settings.dailyGoal'),
            sub: '${settings.dailyGoalMinutes} ${t.t('settings.minutes')}',
            palette: p,
            onTap: () => _goalSheet(context, settings),
          ),
          _SwitchTile(
            icon: Icons.notifications_none,
            label: t.t('settings.notifications'),
            sub: t.t('settings.notificationsSub'),
            value: settings.notificationsEnabled,
            palette: p,
            onChanged: (v) => settings.setNotificationsEnabled(v),
          ),
          _SwitchTile(
            icon: Icons.volume_up_outlined,
            label: t.t('settings.sound'),
            sub: t.t('settings.soundSub'),
            value: settings.soundEnabled,
            palette: p,
            onChanged: (v) => settings.setSoundEnabled(v),
          ),

          _SectionHeader(label: t.t('settings.privacy')),
          _Tile(
            icon: Icons.block_outlined,
            label: t.t('settings.blockedUsers'),
            sub: t.t('settings.blockedUsersSub'),
            palette: p,
            onTap: () => Navigator.pushNamed(context, '/settings/blocked'),
          ),

          _SectionHeader(label: t.t('settings.about')),
          _Tile(
            icon: Icons.info_outline,
            label: t.t('settings.about'),
            sub: 'v1.0.0',
            palette: p,
            onTap: () => _aboutDialog(context, p, t),
          ),

          const SizedBox(height: 12),
          _Tile(
            icon: Icons.logout,
            label: t.t('auth.logout'),
            sub: t.t('settings.signOutSub'),
            danger: true,
            palette: p,
            onTap: () => _signOut(context, t),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Daybook · v1.0.0',
              style: TextStyle(fontSize: 11, color: p.slate),
            ),
          ),
        ],
      ),
    );
  }

  static String _themeLabel(ThemeMode mode, dynamic t) {
    switch (mode) {
      case ThemeMode.light:
        return t.t('settings.themeLight');
      case ThemeMode.dark:
        return t.t('settings.themeDark');
      case ThemeMode.system:
        return t.t('settings.themeSystem');
    }
  }

  static void _themeSheet(BuildContext context, AppSettingsProvider settings) {
    final p = AppPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            _themeRow(ctx, p, settings, ThemeMode.light,
                Icons.wb_sunny_outlined),
            _themeRow(ctx, p, settings, ThemeMode.dark,
                Icons.dark_mode_outlined),
            _themeRow(ctx, p, settings, ThemeMode.system,
                Icons.desktop_windows_outlined),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  static Widget _themeRow(BuildContext ctx, AppPalette p,
      AppSettingsProvider settings, ThemeMode mode, IconData icon) {
    final t = ctx.read<LocaleProvider>().strings;
    final label = _themeLabel(mode, t);
    final active = settings.themeMode == mode;
    return ListTile(
      leading: Icon(icon, color: active ? p.primary : p.slate),
      title: Text(label,
          style: TextStyle(
              fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
      trailing: active
          ? Icon(Icons.check, color: p.primary)
          : null,
      onTap: () {
        settings.setThemeMode(mode);
        Navigator.pop(ctx);
      },
    );
  }

  static void _goalSheet(BuildContext context, AppSettingsProvider settings) {
    final p = AppPalette.of(context);
    final t = context.read<LocaleProvider>().strings;
    const options = [5, 10, 15, 20, 30, 45, 60];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(t.t('settings.dailyGoal'),
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...options.map((mins) {
              final active = settings.dailyGoalMinutes == mins;
              return ListTile(
                title: Text('$mins ${t.t('settings.minutes')}',
                    style: TextStyle(
                        fontWeight:
                            active ? FontWeight.w700 : FontWeight.w500)),
                trailing: active ? Icon(Icons.check, color: p.primary) : null,
                onTap: () {
                  settings.setDailyGoalMinutes(mins);
                  Navigator.pop(ctx);
                },
              );
            }),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  static void _aboutDialog(BuildContext context, AppPalette p, dynamic t) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(t.t('settings.about'),
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(
          t.t('settings.aboutBody'),
          style: TextStyle(fontSize: 13, color: p.slate, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.t('common.close')),
          ),
        ],
      ),
    );
  }

  static void _signOut(BuildContext context, dynamic t) {
    final p = AppPalette.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(t.t('settings.signOutConfirm'),
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(t.t('settings.signOutBody'),
            style: const TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.t('common.cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.rose),
            onPressed: () {
              Navigator.pop(ctx);
              try {
                context.read<AuthProvider>().logout();
              } catch (_) {}
              Navigator.of(context)
                  .pushNamedAndRemoveUntil('/login', (r) => false);
            },
            child: Text(t.t('auth.logout')),
          ),
        ],
      ),
    );
  }
}

// ── Row widgets ──

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w700,
          color: p.slate,
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.sub,
    required this.palette,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final String sub;
  final AppPalette palette;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final accent = danger ? AppColors.rose : p.primary;
    final bg = danger
        ? AppColors.rose.withValues(alpha: 0.1)
        : p.primary.withValues(alpha: 0.1);

    return Material(
      color: p.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.line)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: danger ? AppColors.rose : p.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: TextStyle(fontSize: 12, color: p.slate),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: p.slate),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.label,
    required this.sub,
    required this.value,
    required this.palette,
    required this.onChanged,
  });
  final IconData icon;
  final String label;
  final String sub;
  final bool value;
  final AppPalette palette;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: p.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    )),
                const SizedBox(height: 2),
                Text(sub,
                    style: TextStyle(fontSize: 12, color: p.slate)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: p.primary,
          ),
        ],
      ),
    );
  }
}
