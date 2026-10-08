import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/pro_provider.dart';
import 'pro_texts.dart';
import 'pro_screen.dart';

/// Shown instead of a lesson when the API answers DAILY_LESSON_LIMIT.
class DailyLimitScreen extends StatefulWidget {
  const DailyLimitScreen({super.key});
  @override
  State<DailyLimitScreen> createState() => _DailyLimitScreenState();
}

class _DailyLimitScreenState extends State<DailyLimitScreen> {
  @override
  void initState() {
    super.initState();
    // Gets the reset time for the message.
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ProProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final tx = ProTexts.of(context);
    final resets = context.watch<ProProvider>().resetsAt;
    final time = resets == null ? '' : TimeOfDay.fromDateTime(resets).format(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🌙', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                Text(tx.limitTitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(tx.limitBody(time), textAlign: TextAlign.center),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const ProScreen()),
                    ),
                    child: Text(tx.subscribe),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(tx.back),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
