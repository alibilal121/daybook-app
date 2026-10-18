import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/i18n/l10n.dart';
import '../../widgets/db/db.dart';

/// Modal that collects a TOTP or backup code after the server says 2FA
/// is required. Returns `true` when verify2FA succeeded.
Future<bool> showTwoFAChallenge(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isDismissible: false,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _TwoFAChallengeSheet(),
  );
  return result ?? false;
}

class _TwoFAChallengeSheet extends StatefulWidget {
  const _TwoFAChallengeSheet();

  @override
  State<_TwoFAChallengeSheet> createState() => _TwoFAChallengeSheetState();
}

class _TwoFAChallengeSheetState extends State<_TwoFAChallengeSheet> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _busy = false;
  bool _useBackup = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _error = _useBackup
          ? context.t('auto.enter_a_backup_code')
          : context.t('profile.enter6Digit'));
      return;
    }
    if (!_useBackup && code.length != 6) {
      setState(() => _error = context.t('auto.the_code_is_6_digits'));
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final auth = context.read<AuthProvider>();
    final ok = await auth.verify2FA(code, useBackup: _useBackup);
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      final isNetworkError = auth.last2FAError == TwoFAErrorKind.network;
      setState(() {
        _busy = false;
        _error = isNetworkError
            ? context.t('auto.could_not_reach_the_server_check_your_connection_and_try_aga')
            : (_useBackup
                ? context.t('auto.that_backup_code_is_invalid_or_has_already_been_used')
                : context.t('auto.that_code_did_not_work_try_again'));
      });
      // Network failures aren't the user's fault — keep what they typed so
      // they can just retry instead of re-entering the code.
      if (!isNetworkError) _controller.clear();
      _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: c.border)),
        ),
        padding: const EdgeInsets.fromLTRB(
            DbSpace.x5, DbSpace.x3, DbSpace.x5, DbSpace.x5),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: DbSpace.x4),

              // Title row
              Row(
                children: [
                  Icon(LucideIcons.shieldCheck, size: 22, color: c.primary),
                  const SizedBox(width: DbSpace.x2 + 2),
                  Text(
                    context.t('auto.two_factor_verification'),
                    style: DbType.titleLg.copyWith(color: c.text),
                  ),
                ],
              ),
              const SizedBox(height: DbSpace.x2),
              Text(
                _useBackup
                    ? context.t('auto.enter_one_of_the_backup_codes_you_saved_when_you_enabled_2fa')
                    : context.t('auto.enter_the_6_digit_code_from_your_authenticator_app'),
                style: DbType.body.copyWith(color: c.textMuted, height: 1.4),
              ),
              const SizedBox(height: DbSpace.x5),

              // Code field
              TextField(
                controller: _controller,
                focusNode: _focus,
                enabled: !_busy,
                autofocus: true,
                keyboardType: _useBackup
                    ? TextInputType.text
                    : TextInputType.number,
                inputFormatters: _useBackup
                    ? null
                    : [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                textAlign: _useBackup ? TextAlign.start : TextAlign.center,
                maxLength: _useBackup ? null : 6,
                style: TextStyle(
                  fontSize: _useBackup ? 16 : 28,
                  letterSpacing: _useBackup ? 1.2 : 8,
                  fontWeight: FontWeight.w700,
                  color: c.text,
                ),
                cursorColor: c.primary,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: _useBackup ? 'XXXX-XXXX' : '000000',
                  hintStyle: TextStyle(
                    fontSize: _useBackup ? 16 : 28,
                    letterSpacing: _useBackup ? 1.2 : 8,
                    fontWeight: FontWeight.w600,
                    color: c.textFaint,
                  ),
                  filled: true,
                  fillColor: c.surfaceAlt,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: DbSpace.x4, vertical: DbSpace.x4),
                  border: OutlineInputBorder(
                    borderRadius: DbRadius.rMd,
                    borderSide: BorderSide(color: c.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: DbRadius.rMd,
                    borderSide: BorderSide(color: c.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: DbRadius.rMd,
                    borderSide: BorderSide(color: c.primary, width: 1.6),
                  ),
                ),
                onSubmitted: (_) => _submit(),
              ),

              // Error
              if (_error != null) ...[
                const SizedBox(height: DbSpace.x3),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: DbSpace.x3, vertical: DbSpace.x3),
                  decoration: BoxDecoration(
                    color: c.danger.withValues(alpha: 0.08),
                    borderRadius: DbRadius.rMd,
                    border: Border.all(color: c.danger.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(LucideIcons.alertCircle, size: 18, color: c.danger),
                      const SizedBox(width: DbSpace.x2 + 2),
                      Expanded(
                        child: Text(
                          _error!,
                          style: DbType.caption.copyWith(color: c.danger),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: DbSpace.x4),

              // Submit
              DbButton(
                label: _busy ? context.t('auto.verifying') : context.t('auto.verify'),
                expand: true,
                loading: _busy,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: DbSpace.x2),

              // Toggle backup
              TextButton(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() {
                          _useBackup = !_useBackup;
                          _error = null;
                          _controller.clear();
                        });
                        _focus.requestFocus();
                      },
                child: Text(
                  _useBackup
                      ? context.t('ui.use_authenticator_code_instead')
                      : context.t('ui.use_a_backup_code_instead'),
                  style: DbType.caption.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              // Cancel
              TextButton(
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: Text(
                  context.t('common.cancel'),
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
