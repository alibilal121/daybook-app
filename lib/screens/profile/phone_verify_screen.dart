import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';

/// Phone verification — send OTP, verify, done.
class PhoneVerifyScreen extends StatefulWidget {
  const PhoneVerifyScreen({super.key});
  @override
  State<PhoneVerifyScreen> createState() => _PhoneVerifyScreenState();
}

class _PhoneVerifyScreenState extends State<PhoneVerifyScreen> {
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
      _snack(context.t('auto.enter_a_valid_phone_number'));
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
      _snack(context.t('auto.code_sent'));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = context.t('auto.failed_to_send_code');
      });
    }
  }

  Future<void> _unlinkPhone() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('auto.unlink_phone_number_2')),
        content: Text(
          context.t('auto.you_will_no_longer_be_able_to_sign_in_with_sms_or_receive_sm'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.t('common.cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: DbColors.of(ctx).danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.t('auto.unlink')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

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
        SnackBar(content: Text(context.t('auto.phone_number_unlinked'))),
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
      _snack(context.t('auth.enterCode'));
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
      _snack(context.t('auth.phoneVerified'));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = context.t('auto.invalid_or_expired_code');
      });
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.text,
        titleSpacing: 0,
        title: Text(
          context.t('auto.phone_verification'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: c.text,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: _HairLine(),
        ),
      ),
      body: _loading
          ? const Center(child: DbFormShimmer(fields: 2))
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
      Container(height: 1, color: DbColors.of(context).border);
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.verified, this.phone});
  final bool verified;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final color = verified ? c.primary : c.warning;
    final bg = verified ? c.primarySubtle : c.warning.withValues(alpha: 0.14);
    final fg = c.text;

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
                  verified ? context.t('auth.phoneVerified') : context.t('auto.not_verified'),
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
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.checkCircle, color: c.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.t('auto.your_phone_number_is_confirmed_it_can_be_used_for_account_re'),
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: c.textMuted,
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
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t('auth.enterPhone'),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: c.text,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.t('auto.we_will_send_you_a_one_time_code_by_sms'),
          style: TextStyle(fontSize: 13, color: c.textMuted),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))
          ],
          style: TextStyle(color: c.text),
          decoration: InputDecoration(
            hintText: '+964 770 000 0000',
            filled: true,
            fillColor: c.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: c.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: c.border),
            ),
            prefixIcon: Icon(LucideIcons.phone, size: 18, color: c.textMuted),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : onSend,
          style: FilledButton.styleFrom(
            backgroundColor: c.primary,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: Text(context.t('auto.send_code')),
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
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t('auth.enterCode'),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: c.text,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'We sent a code to $phone',
          style: TextStyle(
            fontSize: 13,
            color: c.textMuted,
          ),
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
            color: c.text,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(
            counterText: '',
            hintText: '000000',
            filled: true,
            fillColor: c.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: c.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: c.border),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: TextStyle(fontSize: 12.5, color: c.danger),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : onVerify,
          style: FilledButton.styleFrom(
            backgroundColor: c.primary,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: Text(context.t('auto.verify')),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: busy ? null : onResend,
          child: Text(context.t('auto.resend_code')),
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
                    Text(context.t('auto.unlink_phone_number'),
                        style: DbType.body.copyWith(
                            color: c.danger,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      context.t('auto.you_will_no_longer_sign_in_with_sms_or_receive_sms_notificat'),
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
