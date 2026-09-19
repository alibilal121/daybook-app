import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/payment_provider.dart';

Future<bool> startCourseCheckout(
  BuildContext context, {
  required String courseId,
  String? successUrl,
  String? cancelUrl,
}) async {
  final provider = context.read<PaymentProvider>();
  final url = await provider.startCheckout(
    courseId: courseId,
    successUrl: successUrl ?? 'https://realtime.erydu.com/app/payment/success',
    cancelUrl: cancelUrl ?? 'https://realtime.erydu.com/app/payment/cancel',
  );
  if (url == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start checkout')),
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
      const SnackBar(content: Text('Could not open checkout')),
    );
  }
  return false;
}
