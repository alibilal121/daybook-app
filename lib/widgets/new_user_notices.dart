import '../core/i18n/l10n.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../providers/pro_provider.dart';

/// Two gentle notices for new learners: confirm your email (banner with resend)
/// and a one-time Pro introduction. Called once when the dashboard opens.
Future<void> showNewUserNotices(BuildContext context) async {
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  final api = context.read<ApiClient>();
  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context);
  final pro = context.read<ProProvider>();

  // 1) Confirm your email.
  try {
    final r = await api.get('/users/me/email-status');
    final verified = !(r.data is Map && r.data['verified'] == false);
    if (!verified && context.mounted) {
      messenger.showMaterialBanner(MaterialBanner(
        leading: const Icon(LucideIcons.mailOpen),
        content: Text(ar ? 'يرجى تأكيد بريدك الإلكتروني. أرسلنا لك رابطًا.' : context.t('ui.please_confirm_your_email_we_sent_you_a_link')),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                final x = await api.post('/users/resend-verification', data: {});
                final tooSoon = x.data is Map && x.data['too_soon'] == true;
                messenger.showSnackBar(SnackBar(
                  content: Text(tooSoon
                      ? (ar ? 'انتظر قليلًا قبل المحاولة مرة أخرى.' : 'Please wait a moment before asking again.')
                      : (ar ? 'تم الإرسال. تحقق من بريدك.' : 'Sent. Check your inbox.')),
                ));
              } catch (_) {}
            },
            child: Text(ar ? 'إعادة الإرسال' : context.t('ui.send_again')),
          ),
          TextButton(onPressed: messenger.hideCurrentMaterialBanner, child: Text(ar ? 'إغلاق' : context.t('notif.close'))),
        ],
      ));
    }
  } catch (e) {
    debugPrint('email-status: $e');
  }

  // 2) One-time Pro introduction (only when free learners have a daily limit).
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('pro_intro_seen') == true) return;
    if (pro.plans.isEmpty && !pro.isPro) await pro.load();
    if (!pro.showsCounter || !context.mounted) return;
    await prefs.setBool('pro_intro_seen', true);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(LucideIcons.award, color: Colors.amber),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(ar ? 'تعلّم أكثر مع إيريدو برو' : context.t('ui.learn_more_with_erydu_pro'),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 8),
              Text(ar
                  ? 'المتعلّمون المجانيون يفتحون عددًا محدودًا من الدروس الجديدة كل يوم. برو يزيل هذا الحد.'
                  : context.t('ui.free_learners_open_a_limited_number_of_new_lessons_each_day_pro_remo')),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      nav.pushNamed('/pro');
                    },
                    child: Text(ar ? 'شاهد برو' : context.t('ui.see_pro')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(ar ? 'لاحقًا' : context.t('ui.later')))),
              ]),
            ],
          ),
        ),
      ),
    );
  } catch (e) {
    debugPrint('pro intro: $e');
  }
}
