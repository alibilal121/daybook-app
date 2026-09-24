import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';

/// Two-factor authentication setup — mirrors React pages/profile/Security2FA.jsx.
///
/// Flow:
///   1. Load current status (GET /2fa/status)
///   2. If disabled → user taps "Enable" → POST /2fa/setup → shows QR + secret
///   3. User enters 6-digit TOTP → POST /2fa/enable → confirmed
///   4. If enabled → show backup codes + "Disable" flow
class Security2FAScreen extends StatefulWidget {
  const Security2FAScreen({super.key});
  @override
  State<Security2FAScreen> createState() => _Security2FAScreenState();
}

class _Security2FAScreenState extends State<Security2FAScreen> {
  bool _loading = true;
  bool _busy = false;
  bool _enabled = false;
  String? _secret;
  String? _qrUrl;
  String? _tempToken; // for enabling after setup

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/2fa/status');
      final d = r.data;
      final enabled =
          d is Map && (d['enabled'] == true || d['isEnabled'] == true);
      if (!mounted) return;
      setState(() {
        _enabled = enabled;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enabled = false;
        _loading = false;
      });
    }
  }

  Future<void> _startSetup() async {
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      final r = await api.post('/2fa/setup');
      final d = r.data is Map ? Map<String, dynamic>.from(r.data) : const {};
      if (!mounted) return;
      setState(() {
        _secret = d['secret']?.toString();
        _qrUrl = d['qrUrl']?.toString() ?? d['otpauth']?.toString();
        _tempToken = d['tempToken']?.toString();
      });
      _showVerifySheet();
    } catch (e) {
      _snack(context.t('auto.failed_to_start_setup'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmEnable(String code) async {
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      final body = <String, dynamic>{'token': code};
      if (_tempToken != null) body['tempToken'] = _tempToken;
      await api.post('/2fa/enable', data: body);
      if (!mounted) return;
      setState(() {
        _enabled = true;
        _secret = null;
        _qrUrl = null;
        _tempToken = null;
      });
      _snack(context.t('profile.twoFAEnabled'));
    } catch (e) {
      _snack('Invalid code — try again');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disable(String code) async {
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/2fa/disable', data: {'token': code});
      if (!mounted) return;
      setState(() => _enabled = false);
      _snack('Two-factor disabled');
    } catch (e) {
      _snack(context.t('profile.twoFADisableFailed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showVerifySheet() {
    final controller = TextEditingController();
    final p = _Palette.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.t('profile.enter6Digit'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.t('auto.open_your_authenticator_app_and_type_the_code_shown_for_dayb'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: p.slate),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofocus: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: 6,
                color: p.ink,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                counterText: '',
                hintText: '000000',
                filled: true,
                fillColor: p.paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.line),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () {
                      final code = controller.text.trim();
                      if (code.length != 6) {
                        _snack(context.t('auto.enter_a_6_digit_code'));
                        return;
                      }
                      Navigator.pop(ctx);
                      _confirmEnable(code);
                    },
              style: FilledButton.styleFrom(
                backgroundColor: p.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                context.t('auto.verify_and_enable'),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.t('common.cancel')),
            ),
          ],
        ),
      ),
    );
  }

  void _showDisableSheet() {
    final controller = TextEditingController();
    final p = _Palette.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Disable 2FA',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.t('auto.enter_your_current_6_digit_code_to_confirm'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: p.slate),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofocus: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: 6,
                color: p.ink,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                counterText: '',
                hintText: '000000',
                filled: true,
                fillColor: p.paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.line),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () {
                      final code = controller.text.trim();
                      if (code.length != 6) {
                        _snack(context.t('auto.enter_a_6_digit_code'));
                        return;
                      }
                      Navigator.pop(ctx);
                      _disable(code);
                    },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Disable 2FA',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.t('common.cancel')),
            ),
          ],
        ),
      ),
    );
  }

  void _copySecret() {
    if (_secret == null) return;
    Clipboard.setData(ClipboardData(text: _secret!));
    _snack(context.t('auto.secret_copied'));
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.ink,
        titleSpacing: 0,
        title: Text(
          context.t('profile.twoFactorAuth'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: p.ink,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: _HairLine(),
        ),
      ),
      body: _loading
          ? const Center(child: DbFormShimmer(fields: 3))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              children: [
                _StatusBanner(enabled: _enabled),
                const SizedBox(height: 20),
                if (!_enabled) ...[
                  _InfoCard(
                    icon: LucideIcons.shield,
                    title: context.t('auto.add_an_extra_layer_of_security'),
                    body: context.t(
                        'auto.when_2fa_is_on_you_will_need_a_code_from_your_authenticator_'),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _busy ? null : _startSetup,
                    icon: const Icon(LucideIcons.qrCode, size: 18),
                    label: const Text('Set up 2FA'),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const _HelpText(),
                ] else ...[
                  _InfoCard(
                    icon: LucideIcons.shieldCheck,
                    title: context.t('auto.you_are_protected'),
                    body: context.t(
                        'auto.2fa_is_active_on_your_account_you_will_be_asked_for_a_code_w'),
                  ),
                  if (_secret != null || _qrUrl != null) ...[
                    const SizedBox(height: 20),
                    _SetupSecretCard(
                      secret: _secret,
                      qrUrl: _qrUrl,
                      onCopy: _copySecret,
                    ),
                  ],
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _showDisableSheet,
                    icon: const Icon(LucideIcons.unlock, size: 18),
                    label: const Text('Disable 2FA'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side:
                          BorderSide(color: Colors.red.withValues(alpha: 0.4)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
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
      Container(height: 1, color: _Palette.of(context).line);
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.enabled});
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final color = enabled ? p.primary : p.warnAccent;
    final bg = enabled ? p.primaryBg : p.warnBg;
    final fg = enabled ? p.primaryInk : p.warnInk;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            enabled ? LucideIcons.shieldCheck : LucideIcons.shield,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              enabled ? '2FA is enabled' : '2FA is not enabled',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: p.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: p.slate,
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupSecretCard extends StatelessWidget {
  const _SetupSecretCard({
    required this.secret,
    required this.qrUrl,
    required this.onCopy,
  });
  final String? secret;
  final String? qrUrl;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('auto.setup_details'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 12),
          if (qrUrl != null)
            SelectableText(
              qrUrl!,
              style: TextStyle(
                fontSize: 11,
                color: p.slate,
              ),
            ),
          if (secret != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: p.paper,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.line),
                    ),
                    child: SelectableText(
                      secret!,
                      style: TextStyle(
                        fontSize: 13,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5,
                        color: p.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: context.t('auto.copy_secret'),
                  icon: const Icon(LucideIcons.copy, size: 18),
                  color: p.primary,
                  onPressed: onCopy,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HelpText extends StatelessWidget {
  const _HelpText();
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'Compatible with Google Authenticator, Authy, 1Password, and any TOTP app.',
        style: TextStyle(
          fontSize: 12,
          height: 1.4,
          color: p.slate,
        ),
      ),
    );
  }
}

class _Palette {
  const _Palette({
    required this.paper,
    required this.surface,
    required this.ink,
    required this.slate,
    required this.line,
    required this.primary,
    required this.primaryBg,
    required this.primaryInk,
    required this.warnAccent,
    required this.warnBg,
    required this.warnInk,
  });

  final Color paper;
  final Color surface;
  final Color ink;
  final Color slate;
  final Color line;
  final Color primary;
  final Color primaryBg;
  final Color primaryInk;
  final Color warnAccent;
  final Color warnBg;
  final Color warnInk;

  static _Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const light = _Palette(
    paper: Color(0xFFFAFAFA),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF18181B),
    slate: Color(0xFF71717A),
    line: Color(0xFFE4E4E7),
    primary: Color(0xFF059669),
    primaryBg: Color(0xFFECFDF5),
    primaryInk: Color(0xFF064E3B),
    warnAccent: Color(0xFFF59E0B),
    warnBg: Color(0xFFFFFBEB),
    warnInk: Color(0xFF78350F),
  );

  static const dark = _Palette(
    paper: Color(0xFF0C1311),
    surface: Color(0xFF141C19),
    ink: Color(0xFFE8EFEA),
    slate: Color(0xFF91A39B),
    line: Color(0xFF22302B),
    primary: Color(0xFF52C2A8),
    primaryBg: Color(0xFF1A302B),
    primaryInk: Color(0xFFB9F3E4),
    warnAccent: Color(0xFFFBBF24),
    warnBg: Color(0xFF332711),
    warnInk: Color(0xFFF0B760),
  );
}
