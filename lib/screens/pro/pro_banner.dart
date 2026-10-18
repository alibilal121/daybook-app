import '../../widgets/db/db.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/pro_provider.dart';
import 'pro_texts.dart';

/// Strip with today's free-lesson count for free learners; empty for Pro or when there is no limit.
class ProBanner extends StatefulWidget {
  const ProBanner({super.key});
  @override
  State<ProBanner> createState() => _ProBannerState();
}

class _ProBannerState extends State<ProBanner> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ProProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProProvider>();
    if (!p.showsCounter) return const SizedBox.shrink();
    final tx = ProTexts.of(context);
    return SafeArea(
      top: false,
      child: Material(
        color: DbColors.of(context).primarySubtle,
        child: InkWell(
          onTap: () => Navigator.of(context).pushNamed('/pro'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(tx.usedToday(p.dailyUsed, p.dailyLimit),
                      style: TextStyle(fontWeight: FontWeight.w800, color: DbColors.of(context).text)),
                ),
                Text(tx.subscribe, style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
