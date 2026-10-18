import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../core/i18n/l10n.dart';

/// Facebook-style account deletion.
/// Two confirmations: password + type the word DELETE.
/// Schedules deletion 30 days out — the user has until then to cancel.
class DeleteAccountModal extends StatefulWidget {
  final VoidCallback onSuccess;
  const DeleteAccountModal({super.key, required this.onSuccess});

  @override
  State<DeleteAccountModal> createState() => _DeleteAccountModalState();
}

class _DeleteAccountModalState extends State<DeleteAccountModal> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_busy &&
      _passwordCtrl.text.isNotEmpty &&
      _confirmCtrl.text.trim() == 'DELETE';

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = context.read<ApiClient>();
      await api.post('/users/me/delete', data: {
        'password': _passwordCtrl.text,
        'confirm': 'DELETE',
      });
      if (!mounted) return;
      widget.onSuccess();
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = context.t('auto.failed_to_schedule_deletion_check_your_password');
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final c = DbColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(LucideIcons.alertTriangle, size: 20, color: c.danger),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'حذف الحساب' : context.t('auto.delete_account'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAr
                              ? 'فترة سماح 30 يومًا. سجّل الدخول خلالها لإلغاء الحذف.'
                              : context.t('ui.30_day_grace_period_log_in_to_cancel'),
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Password
              Text(
                isAr ? 'كلمة المرور' : context.t('auto.your_password'),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: c.text),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 14),

              // Confirm text
              Text(
                isAr ? 'اكتب DELETE للتأكيد' : context.t('auto.type_delete'),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: c.text),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _confirmCtrl,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'DELETE',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),

              const SizedBox(height: 16),

              // Amber info block
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.warning.withValues(alpha: isDark ? 0.14 : 0.10),
                  border: Border.all(color: c.warning.withValues(alpha: 0.4)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('auto.what_happens'),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.text),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? '• يتم تعطيل حسابك فورًا.\n• سجّل الدخول خلال 30 يومًا للإلغاء.\n• بعد 30 يومًا سيتم الحذف نهائيًا.'
                          : context.t('ui.your_account_is_deactivated_immediately_log_in_within_30_days_to_can'),
                      style: TextStyle(fontSize: 11.5, color: c.textMuted, height: 1.4),
                    ),
                  ],
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: c.danger, fontSize: 12),
                ),
              ],

              const SizedBox(height: 20),

              // Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    child: Text(isAr ? 'إلغاء' : context.t('adv.cancel')),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _canSubmit ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.danger,
                      disabledBackgroundColor: c.danger.withValues(alpha: 0.4),
                    ),
                    icon: _busy
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(LucideIcons.trash2, size: 14),
                    label: Text(isAr ? 'حذف الحساب' : context.t('auto.delete_my_account')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
