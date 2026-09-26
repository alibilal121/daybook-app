import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../db/db_shimmer_loading.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/i18n/l10n.dart';
import '../../screens/auth/two_fa_challenge_sheet.dart';

/// Renders "Sign in with Google" + "Sign in with Apple" buttons,
/// but only if the admin panel has them enabled.
///
/// Usage:
///   SocialButtons(onSuccess: () => Navigator.pushReplacementNamed(context, '/dashboard'))
class SocialButtons extends StatefulWidget {
  const SocialButtons({super.key, this.onSuccess});
  final VoidCallback? onSuccess;

  @override
  State<SocialButtons> createState() => _SocialButtonsState();
}

class _SocialButtonsState extends State<SocialButtons> {
  bool _google = false;
  bool _apple = false;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/auth/providers');
      final data = res.data;
      if (mounted && data is Map) {
        setState(() {
          _google = (data['google']?['enabled'] == true);
          _apple = (data['apple']?['enabled'] == true);
          _loading = false;
        });
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleGoogle() async {
    if (_busy) return;
    setState(() => _busy = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginWithGoogle();
    if (mounted) {
      setState(() => _busy = false);
      if (ok) {
        widget.onSuccess?.call();
      } else if (auth.pending2FAToken != null) {
        // Account has 2FA: ask for the code, same sheet as password login.
        final verified = await showTwoFAChallenge(context);
        if (!mounted) return;
        if (verified) {
          widget.onSuccess?.call();
        } else {
          auth.cancel2FA();
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('auto.google_sign_in_failed'))),
        );
      }
    }
  }

  Future<void> _handleApple() async {
    if (_busy) return;
    setState(() => _busy = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginWithApple();
    if (mounted) {
      setState(() => _busy = false);
      if (ok) {
        widget.onSuccess?.call();
      } else if (auth.pending2FAToken != null) {
        // Account has 2FA: ask for the code, same sheet as password login.
        final verified = await showTwoFAChallenge(context);
        if (!mounted) return;
        if (verified) {
          widget.onSuccess?.call();
        } else {
          auth.cancel2FA();
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('auto.apple_sign_in_failed'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || (!_google && !_apple)) return const SizedBox.shrink();

    return Column(
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                context.t('auto.or_continue_with'),
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).disabledColor,
                ),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        if (_google)
          _socialButton(
            key: const ValueKey('google'),
            onTap: _handleGoogle,
            background: Colors.white,
            border: Colors.grey.shade300,
            foreground: Colors.black87,
            label: context.t('auto.sign_in_with_google'),
            icon: _googleIcon(),
          ),
        if (_google && _apple) const SizedBox(height: 10),
        if (_apple)
          _socialButton(
            key: const ValueKey('apple'),
            onTap: _handleApple,
            background: Colors.black,
            border: Colors.black,
            foreground: Colors.white,
            label: context.t('auto.sign_in_with_apple'),
            icon: const Icon(LucideIcons.apple, size: 20, color: Colors.white),
          ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: SizedBox(
              height: 18,
              width: 18,
              child: DbInlineShimmer(width: 44, height: 12),
            ),
          ),
      ],
    );
  }

  Widget _socialButton({
    required Key key,
    required VoidCallback onTap,
    required Color background,
    required Color border,
    required Color foreground,
    required String label,
    required Widget icon,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: key,
        onPressed: _busy ? null : onTap,
        icon: icon,
        label: Text(label, style: TextStyle(color: foreground)),
        style: OutlinedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: BorderSide(color: border),
        ),
      ),
    );
  }

  Widget _googleIcon() {
    // Simple "G" colored circle — no external asset needed
    if (kIsWeb) {
      return const Icon(Icons.g_mobiledata, size: 26);
    }
    return RichText(
      text: const TextSpan(
        children: [
          TextSpan(
            text: 'G',
            style: TextStyle(
              color: Color(0xFF4285F4),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
