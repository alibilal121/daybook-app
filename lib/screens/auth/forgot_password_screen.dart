import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/i18n/l10n.dart';
import '../../widgets/db/db.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final email = _email.text.trim();
    if (email.isEmpty) return;
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/auth/forgot', data: {'email': email});
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) {
        final msg = e is ApiException
            ? e.message
            : context.t('auto.something_went_wrong_please_check_your_connection_and_try_ag');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('auto.reset_password'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_sent)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.success.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('auto.check_your_email'),
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: c.text)),
                  const SizedBox(height: 8),
                  Text(
                    context.t('auto.if_an_account_exists_with_that_email_we_sent_a_reset_link_ch'),
                    style: TextStyle(fontSize: 13, color: c.textMuted),
                  ),
                ],
              ),
            )
          else ...[
            Text(context.t('auto.enter_your_email'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              context.t('auto.we_will_send_you_a_link_to_reset_your_password'),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: context.t('auth.email'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _send,
              child: Text(_busy ? context.t('auto.sending') : context.t('auto.send_reset_link')),
            ),
          ],
        ],
      ),
    );
  }
}
