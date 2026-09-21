import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../theme/tokens.dart';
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
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _error =
          _useBackup ? 'Enter a backup code' : 'Enter the 6-digit code');
      return;
    }
    if (!_useBackup && code.length != 6) {
      setState(() => _error = 'The code is 6 digits');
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
      setState(() {
        _busy = false;
        _error = 'That code did not work. Try again.';
      });
      _controller.clear();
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
                    'Two-factor verification',
                    style: DbType.titleLg.copyWith(color: c.text),
                  ),
                ],
              ),
              const SizedBox(height: DbSpace.x2),
              Text(
                _useBackup
                    ? 'Enter one of the backup codes you saved when you enabled 2FA.'
                    : 'Enter the 6-digit code from your authenticator app.',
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
                label: _busy ? 'Verifying…' : 'Verify',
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
                      ? 'Use authenticator code instead'
                      : 'Use a backup code instead',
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
                  'Cancel',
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
