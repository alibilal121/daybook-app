import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/pro_provider.dart';
import 'manual_pay_panel.dart';
import 'pro_texts.dart';

/// Pro status, plans, checkout and billing portal. Same behaviour as the web /pro page.
class ProScreen extends StatefulWidget {
  const ProScreen({super.key});
  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  String _busy = '';
  String _error = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ProProvider>().load());
  }

  Future<void> _open(Future<String?> Function() start, String key, ProTexts tx) async {
    setState(() {
      _busy = key;
      _error = '';
    });
    final url = await start();
    if (!mounted) return;
    if (url == null || !await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      setState(() => _error = tx.failed);
    }
    if (mounted) setState(() => _busy = '');
  }

  String _date(DateTime d) => MaterialLocalizations.of(context).formatMediumDate(d);

  @override
  Widget build(BuildContext context) {
    final tx = ProTexts.of(context);
    final p = context.watch<ProProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(tx.title)),
      body: p.loading && p.plans.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(Icons.auto_awesome, size: 48, color: Colors.amber),
                const SizedBox(height: 8),
                Text(tx.subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.isPro ? tx.youArePro : tx.freePlan,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                        if (p.isPro && p.periodEnd != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(p.cancelAtPeriodEnd
                                ? tx.endsOn(_date(p.periodEnd!))
                                : tx.proUntil(_date(p.periodEnd!))),
                          ),
                        if (p.pastDue)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(tx.pastDue, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                          ),
                        if (p.showsCounter)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(tx.usedToday(p.dailyUsed, p.dailyLimit)),
                          ),
                        if (p.source == 'stripe')
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: OutlinedButton(
                              onPressed: _busy.isNotEmpty ? null : () => _open(p.openPortal, 'portal', tx),
                              child: Text(tx.manage),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (!p.isPro && p.plans.isEmpty) Center(child: Text(tx.none)),
                if (!p.isPro)
                  for (final plan in p.plans)
                    Card(
                      color: Colors.amber.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    tx.ar && plan.nameAr.isNotEmpty ? plan.nameAr : plan.nameEn,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                                  ),
                                ),
                                Text(
                                  '${plan.price.toStringAsFixed(plan.price % 1 == 0 ? 0 : 2)} ${plan.currency} / ${plan.interval == 'year' ? tx.year : tx.month}',
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                            if ((tx.ar && plan.descriptionAr.isNotEmpty ? plan.descriptionAr : plan.descriptionEn).isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(tx.ar && plan.descriptionAr.isNotEmpty ? plan.descriptionAr : plan.descriptionEn),
                              ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _busy.isNotEmpty ? null : () => _open(() => p.startCheckout(plan.code), plan.code, tx),
                                child: Text(tx.subscribe),
                              ),
                            ),
                            ManualPayPanel(item: {'plan_code': plan.code}),
                          ],
                        ),
                      ),
                    ),
                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
    );
  }
}
