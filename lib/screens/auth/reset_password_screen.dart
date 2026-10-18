import '../../widgets/db/db.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/i18n/l10n.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.token});
  final String token;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _ok = false;
  bool _show = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (widget.token.trim().isEmpty) {
      _snack(context.t('auto.this_reset_link_is_invalid_or_missing_request_a_new_one'));
      return;
    }
    final p = _password.text.trim();
    final c = _confirm.text.trim();
    if (p.length < 6) {
      _snack(context.t('auth.passwordTooShort'));
      return;
    }
    if (p != c) {
      _snack(context.t('auth.passwordMismatch'));
      return;
    }
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/auth/reset', data: {
        'token': widget.token,
        'password': p,
      });
      if (mounted) setState(() => _ok = true);
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException
          ? e.message
          : context.t('auto.something_went_wrong_please_check_your_connection_and_try_ag');
      _snack(msg);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('auto.new_password'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_ok)
            Card(
              color: DbColors.of(context).primarySubtle,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('auto.password_updated'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(context.t('auto.you_can_now_sign_in_with_your_new_password'),
                        style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            )
          else ...[
            Text(context.t('auto.choose_a_new_password'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            TextField(
              controller: _password,
              obscureText: !_show,
              decoration: InputDecoration(
                labelText: context.t('auto.new_password'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                suffixIcon: IconButton(
                  icon: Icon(_show ? LucideIcons.eyeOff : LucideIcons.eye),
                  onPressed: () => setState(() => _show = !_show),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirm,
              obscureText: !_show,
              decoration: InputDecoration(
                labelText: context.t('auto.confirm_password'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? context.t('auto.saving') : context.t('auto.reset_password')),
            ),
          ],
        ],
      ),
    );
  }
}
