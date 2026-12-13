import 'package:daybook_app/core/config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/payment_provider.dart';
import '../i18n/l10n.dart';

Future<bool> startCourseCheckout(
  BuildContext context, {
  required String courseId,
  String? successUrl,
  String? cancelUrl,
}) async {
  final provider = context.read<PaymentProvider>();
  final url = await provider.startCheckout(
    courseId: courseId,
    successUrl: successUrl ?? '${AppConfig.apiOrigin}/app/payment/success',
    cancelUrl: cancelUrl ?? '${AppConfig.apiOrigin}/app/payment/cancel',
  );
  if (url == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.could_not_start_checkout'))),
      );
    }
    return false;
  }
  final uri = Uri.parse(url);
  if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    return true;
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.t('auto.could_not_open_checkout'))),
    );
  }
  return false;
}
