import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../core/i18n/l10n.dart';

/// Amber banner shown at the top of any screen when the account is
/// scheduled for deletion. Click "Cancel deletion" to restore it.
class DeleteAccountBanner extends StatefulWidget {
  const DeleteAccountBanner({super.key});

  @override
  State<DeleteAccountBanner> createState() => _DeleteAccountBannerState();
}

class _DeleteAccountBannerState extends State<DeleteAccountBanner> {
  bool _busy = false;
  bool _hidden = false;

  Future<void> _cancel() async {
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      final auth = context.read<AuthProvider>();
      await api.post('/users/me/cancel-delete');
      final current = auth.user;
      if (current != null) {
        await auth.updateUser(current.copyWith(clearDeletion: true));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.account_restored'))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.failed_to_cancel_deletion'))),
      );
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();

    final user = context.watch<AuthProvider>().user;
    if (user == null || !user.pendingDeletion) return const SizedBox.shrink();

    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final when = user.deletionScheduledAt;
    final whenText = when == null
        ? ''
        : '${when.day}/${when.month}/${when.year}';
    final c = DbColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: c.warning.withValues(alpha: isDark ? 0.16 : 0.10),
        border: Border(bottom: BorderSide(color: c.warning.withValues(alpha: 0.4))),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.alertTriangle, size: 18, color: c.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isAr
                      ? 'سيتم حذف حسابك في $whenText'
                      : context.t('ui.your_account_will_be_deleted_on', {'v0': (whenText).toString()}),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.text,
                  ),
                ),
                Text(
                  isAr
                      ? 'سجّل الدخول خلال 30 يومًا للإلغاء.'
                      : context.t('ui.log_in_within_30_days_to_keep_your_account'),
                  style: TextStyle(
                    fontSize: 11,
                    color: c.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _busy ? null : _cancel,
            style: FilledButton.styleFrom(
              backgroundColor: c.warning,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 32),
            ),
            child: _busy
                ? const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                  )
                : Text(
                    isAr ? 'إلغاء الحذف' : context.t('adv.cancel'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.x, size: 16),
            onPressed: () => setState(() => _hidden = true),
            color: c.textMuted,
            tooltip: isAr ? 'إخفاء' : context.t('auto.hide_for_now'),
          ),
        ],
      ),
    );
  }
}
