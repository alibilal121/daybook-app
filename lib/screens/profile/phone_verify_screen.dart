import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

/// Phone verification — send OTP, verify, done.
class PhoneVerifyScreen extends StatefulWidget {
  const PhoneVerifyScreen({super.key});
  @override
  State<PhoneVerifyScreen> createState() => _PhoneVerifyScreenState();
}

class _PhoneVerifyScreenState extends State<PhoneVerifyScreen> {
  static const paper = Color(0xFFFAFAFA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const primary = Color(0xFF059669);
  static const primaryBg = Color(0xFFECFDF5);
  static const primaryInk = Color(0xFF064E3B);

  final _phoneCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  bool _loading = true;
  bool _busy = false;
  bool _verified = false;
  String? _phone;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/auth/sms/status');
      final d = r.data is Map ? Map<String, dynamic>.from(r.data) : const {};
      if (!mounted) return;
      setState(() {
        _verified = d['verified'] == true;
        _phone = d['phone']?.toString();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendCode() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length < 6) {
      _snack('Enter a valid phone number');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = context.read<ApiClient>();
      await api.post('/auth/sms/send-otp', data: {'phone': phone});
      if (!mounted) return;
      setState(() {
        _phone = phone;
        _busy = false;
      });
      _snack('Code sent');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Failed to send code';
      });
    }
  }

  Future<void> _unlinkPhone() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unlink phone number?'),
        content: const Text(
          'You will no longer be able to sign in with SMS or receive SMS notifications.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: DbColors.of(ctx).danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Unlink'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _loading = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/auth/sms/unlink');
      if (!mounted) return;
      setState(() {
        _phone = null;
        _verified = false;
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number unlinked')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unlink failed: $e')),
      );
    }
  }

  Future<void> _verify() async {
    final code = _codeCtrl.text.trim();
    if (code.length < 4) {
      _snack('Enter the code');
      return;
    }
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/auth/sms/verify-otp', data: {'phone': _phone, 'code': code});
      if (!mounted) return;
      setState(() {
        _verified = true;
        _busy = false;
      });
      _snack('Phone verified');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Invalid or expired code';
      });
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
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
          'Phone verification',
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
          ? const Center(child: const DbFormShimmer(fields: 2))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              children: [
                _StatusBanner(verified: _verified, phone: _phone),
                const SizedBox(height: 24),
                if (_verified) ...[
                  _VerifiedInfo(),
                  const SizedBox(height: DbSpace.x5),
                  _UnlinkButton(onPressed: _unlinkPhone),
                ] else if (_phone == null)
                  _EnterPhoneForm(
                    controller: _phoneCtrl,
                    busy: _busy,
                    onSend: _sendCode,
                  )
                else
                  _EnterCodeForm(
                    phone: _phone!,
                    controller: _codeCtrl,
                    busy: _busy,
                    error: _error,
                    onResend: _sendCode,
                    onVerify: _verify,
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
      Container(height: 1, color: _PhoneVerifyScreenState.line);
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.verified, this.phone});
  final bool verified;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final color =
        verified ? _PhoneVerifyScreenState.primary : Colors.amber.shade700;
    final bg =
        verified ? _PhoneVerifyScreenState.primaryBg : const Color(0xFFFFFBEB);
    final fg =
        verified ? _PhoneVerifyScreenState.primaryInk : const Color(0xFF78350F);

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
            verified ? LucideIcons.badgeCheck : LucideIcons.smartphone,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  verified ? 'Phone verified' : 'Not verified',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                if (phone != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    phone!,
                    style: TextStyle(
                        fontSize: 12, color: fg.withValues(alpha: 0.8)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedInfo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _PhoneVerifyScreenState.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _PhoneVerifyScreenState.line),
      ),
      child: const Row(
        children: [
          Icon(LucideIcons.checkCircle,
              color: _PhoneVerifyScreenState.primary, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your phone number is confirmed. It can be used for account recovery and login.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: _PhoneVerifyScreenState.slate,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnterPhoneForm extends StatelessWidget {
  const _EnterPhoneForm({
    required this.controller,
    required this.busy,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool busy;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Enter your phone number',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: _PhoneVerifyScreenState.ink,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'We will send you a one-time code by SMS.',
          style: TextStyle(fontSize: 13, color: _PhoneVerifyScreenState.slate),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))
          ],
          decoration: InputDecoration(
            hintText: '+964 770 000 0000',
            filled: true,
            fillColor: _PhoneVerifyScreenState.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _PhoneVerifyScreenState.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _PhoneVerifyScreenState.line),
            ),
            prefixIcon: const Icon(LucideIcons.phone, size: 18),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : onSend,
          style: FilledButton.styleFrom(
            backgroundColor: _PhoneVerifyScreenState.primary,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: const Text('Send code'),
        ),
      ],
    );
  }
}

class _EnterCodeForm extends StatelessWidget {
  const _EnterCodeForm({
    required this.phone,
    required this.controller,
    required this.busy,
    required this.error,
    required this.onResend,
    required this.onVerify,
  });
  final String phone;
  final TextEditingController controller;
  final bool busy;
  final String? error;
  final VoidCallback onResend;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Enter the code',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: _PhoneVerifyScreenState.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'We sent a code to $phone',
          style: const TextStyle(
            fontSize: 13,
            color: _PhoneVerifyScreenState.slate,
          ),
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
            fillColor: _PhoneVerifyScreenState.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _PhoneVerifyScreenState.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _PhoneVerifyScreenState.line),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: const TextStyle(fontSize: 12.5, color: Colors.red),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : onVerify,
          style: FilledButton.styleFrom(
            backgroundColor: _PhoneVerifyScreenState.primary,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: const Text('Verify'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: busy ? null : onResend,
          child: const Text('Resend code'),
        ),
      ],
    );
  }
}


class _UnlinkButton extends StatelessWidget {
  const _UnlinkButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: DbSpace.x5, vertical: DbSpace.x4),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.phoneOff, size: 20, color: c.danger),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Unlink phone number',
                        style: DbType.body.copyWith(
                            color: c.danger,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      'You will no longer sign in with SMS or receive SMS notifications.',
                      style: DbType.caption.copyWith(color: c.textMuted),
                    ),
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
