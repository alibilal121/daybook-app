import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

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
  // Palette
  static const paper = Color(0xFFFAFAFA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const primary = Color(0xFF059669);
  static const primaryBg = Color(0xFFECFDF5);
  static const primaryInk = Color(0xFF064E3B);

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
      _snack('Failed to start setup');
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
      _snack('Two-factor authentication enabled');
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
      _snack('Failed to disable');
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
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
                  color: line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Enter the 6-digit code',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Open your authenticator app and type the code shown for Daybook.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: slate),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofocus: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: 6,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                counterText: '',
                hintText: '000000',
                filled: true,
                fillColor: paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: line),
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
                        _snack('Enter a 6-digit code');
                        return;
                      }
                      Navigator.pop(ctx);
                      _confirmEnable(code);
                    },
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Verify and enable',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDisableSheet() {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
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
                  color: line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Disable 2FA',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter your current 6-digit code to confirm.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: slate),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofocus: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: 6,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                counterText: '',
                hintText: '000000',
                filled: true,
                fillColor: paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: line),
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
                        _snack('Enter a 6-digit code');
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
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  void _copySecret() {
    if (_secret == null) return;
    Clipboard.setData(ClipboardData(text: _secret!));
    _snack('Secret copied');
  }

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
          'Two-factor authentication',
          style: TextStyle(
            fontSize: 17,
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
      body: _loading
          ? const Center(child: const DbFormShimmer(fields: 3))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              children: [
                _StatusBanner(enabled: _enabled),
                const SizedBox(height: 20),
                if (!_enabled) ...[
                  const _InfoCard(
                    icon: LucideIcons.shield,
                    title: 'Add an extra layer of security',
                    body:
                        'When 2FA is on, you will need a code from your authenticator app '
                        'every time you log in on a new device.',
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _busy ? null : _startSetup,
                    icon: const Icon(LucideIcons.qrCode, size: 18),
                    label: const Text('Set up 2FA'),
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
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
                  const _InfoCard(
                    icon: LucideIcons.shieldCheck,
                    title: 'You are protected',
                    body:
                        '2FA is active on your account. You will be asked for a code '
                        'when signing in on new devices.',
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
      Container(height: 1, color: _Security2FAScreenState.line);
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.enabled});
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? _Security2FAScreenState.primary : Colors.amber;
    final bg =
        enabled ? _Security2FAScreenState.primaryBg : const Color(0xFFFFFBEB);
    final fg =
        enabled ? _Security2FAScreenState.primaryInk : const Color(0xFF78350F);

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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _Security2FAScreenState.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Security2FAScreenState.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: _Security2FAScreenState.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _Security2FAScreenState.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: _Security2FAScreenState.slate,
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _Security2FAScreenState.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Security2FAScreenState.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Setup details',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _Security2FAScreenState.ink,
            ),
          ),
          const SizedBox(height: 12),
          if (qrUrl != null)
            SelectableText(
              qrUrl!,
              style: const TextStyle(
                fontSize: 11,
                color: _Security2FAScreenState.slate,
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
                      color: _Security2FAScreenState.paper,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _Security2FAScreenState.line),
                    ),
                    child: SelectableText(
                      secret!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5,
                        color: _Security2FAScreenState.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Copy secret',
                  icon: const Icon(LucideIcons.copy, size: 18),
                  color: _Security2FAScreenState.primary,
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
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'Compatible with Google Authenticator, Authy, 1Password, and any TOTP app.',
        style: TextStyle(
          fontSize: 12,
          height: 1.4,
          color: _Security2FAScreenState.slate,
        ),
      ),
    );
  }
}
