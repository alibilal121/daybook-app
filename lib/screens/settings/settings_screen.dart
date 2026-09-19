import 'package:flutter/material.dart';

/// Main settings menu — mirrors React's pages/profile/Settings.jsx.
/// Links to existing sub-screens; shows SnackBar for stubs.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // Palette — zinc + emerald tokens
  static const paper = Color(0xFFFAFAFA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const primary = Color(0xFF059669);
  static const primaryBg = Color(0xFFECFDF5);
  static const primaryInk = Color(0xFF064E3B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        titleSpacing: 0,
        title: const Text(
          'Settings',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: ink,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: _HairLine(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
        children: [
          _SectionHeader(label: 'ACCOUNT'),
          _SettingTile(
            icon: Icons.person_outline,
            label: 'Profile',
            sub: 'Name, email, avatar',
            onTap: (ctx) => Navigator.pushNamed(ctx, '/profile'),
          ),
          _SettingTile(
            icon: Icons.lock_outline,
            label: 'Two-factor authentication',
            sub: 'Add an extra layer of security',
            onTap: (ctx) => Navigator.pushNamed(ctx, '/profile/security'),
          ),
          _SettingTile(
            icon: Icons.phone_iphone_outlined,
            label: 'Phone verification',
            sub: 'Verify your phone number',
            onTap: (ctx) => Navigator.pushNamed(ctx, '/profile/phone'),
          ),
          _SectionDivider(),
          _SectionHeader(label: 'PREFERENCES'),
          _SettingTile(
            icon: Icons.language_outlined,
            label: 'Language',
            sub: 'App display language',
            onTap: (ctx) => Navigator.pushNamed(ctx, '/settings/language'),
          ),
          _SettingTile(
            icon: Icons.palette_outlined,
            label: 'Theme',
            sub: 'Light, dark, or system',
            onTap: (ctx) => _themeSheet(ctx),
          ),
          _SettingTile(
            icon: Icons.notifications_none,
            label: 'Notifications',
            sub: 'Push and in-app alerts',
            onTap: (ctx) => Navigator.pushNamed(ctx, '/notifications'),
          ),
          _SectionDivider(),
          _SectionHeader(label: 'PRIVACY'),
          _SettingTile(
            icon: Icons.block_outlined,
            label: 'Blocked users',
            sub: 'People you have blocked',
            onTap: (ctx) => Navigator.pushNamed(ctx, '/settings/blocked'),
          ),
          _SectionDivider(),
          _SectionHeader(label: 'ABOUT'),
          _SettingTile(
            icon: Icons.info_outline,
            label: 'About Daybook',
            sub: 'Version 1.0.0',
            onTap: (ctx) => _aboutSheet(ctx),
          ),
          _SettingTile(
            icon: Icons.logout,
            label: 'Sign out',
            sub: 'Log out of your account',
            danger: true,
            onTap: (ctx) => _signOut(ctx),
          ),
          const SizedBox(height: 32),
          const Center(
            child: Text(
              'Daybook · v1.0.0',
              style: TextStyle(fontSize: 11, color: slate),
            ),
          ),
        ],
      ),
    );
  }

  // ── Stubs ────────────────────────────────────────────────────────────

  static void _themeSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Theme',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined, color: slate),
              title: const Text('Light'),
              onTap: () => Navigator.pop(ctx),
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode_outlined, color: slate),
              title: const Text('Dark'),
              onTap: () => Navigator.pop(ctx),
            ),
            ListTile(
              leading: const Icon(Icons.desktop_windows_outlined, color: slate),
              title: const Text('System default'),
              trailing: const Icon(Icons.check, color: primary),
              onTap: () => Navigator.pop(ctx),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  static void _aboutSheet(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        title: const Text(
          'About Daybook',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version 1.0.0', style: TextStyle(fontSize: 13)),
            SizedBox(height: 8),
            Text(
              'Learn languages, track your day, and connect with friends.',
              style: TextStyle(fontSize: 12.5, color: slate),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(foregroundColor: primary),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  static void _signOut(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        title: const Text(
          'Sign out?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        content: const Text(
          'You will need to log in again to use Daybook.',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              // TODO: wire to AuthProvider.logout() once ready
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sign out — coming soon')),
              );
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════

class _HairLine extends StatelessWidget {
  const _HairLine();
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: SettingsScreen.line);
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();
  @override
  Widget build(BuildContext context) => const SizedBox(height: 8);
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w600,
          color: SettingsScreen.slate,
        ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.label,
    required this.sub,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final String sub;
  final void Function(BuildContext) onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    const surface = SettingsScreen.surface;
    const line = SettingsScreen.line;
    const ink = SettingsScreen.ink;
    const slate = SettingsScreen.slate;
    const primaryBg = SettingsScreen.primaryBg;
    const primary = SettingsScreen.primary;

    final fg = danger ? Colors.red : ink;

    return Material(
      color: surface,
      child: InkWell(
        onTap: () => onTap(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: line, width: 1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: danger ? const Color(0xFFFEF2F2) : primaryBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 18,
                  color: danger ? Colors.red : primary,
                ),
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
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 12,
                        color: slate,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: danger ? Colors.red.withValues(alpha: 0.5) : slate,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
