import '../../widgets/db/db.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/pro_provider.dart';
import 'pro_texts.dart';

/// Pay by transfer: Iraqi wallets (ZainCash, Asia, Qi, FastPay, Nass…), bank, cash or WhatsApp.
/// Same steps as the web app: choose a method, see amount / account / instructions, open WhatsApp
/// with the order filled in, enter the transfer number for review.
class ManualPayPanel extends StatefulWidget {
  const ManualPayPanel({super.key, required this.item});

  /// What is being bought, for example {'plan_code': 'pro-month'} or {'course_id': 'english-essentials'}.
  final Map<String, dynamic> item;

  @override
  State<ManualPayPanel> createState() => _ManualPayPanelState();
}

class _ManualPayPanelState extends State<ManualPayPanel> {
  bool _open = false;
  bool _busy = false;
  bool _done = false;
  String _error = '';
  List<Map<String, dynamic>>? _methods;
  String? _contact;
  Map<String, dynamic>? _pay;
  final _ref = TextEditingController();

  @override
  void dispose() {
    _ref.dispose();
    super.dispose();
  }

  Future<void> _openPanel() async {
    setState(() => _open = true);
    final p = context.read<ProProvider>();
    final methods = await p.loadPayMethods();
    final contact = await p.loadWhatsAppContact();
    if (!mounted) return;
    setState(() {
      _methods = methods;
      _contact = contact;
    });
  }

  Future<void> _start(ProTexts tx, Map<String, dynamic> m) async {
    setState(() {
      _busy = true;
      _error = '';
    });
    final out = await context.read<ProProvider>().startManualPayment(widget.item, m['code'].toString());
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (out == null) {
        _error = tx.payError;
      } else {
        _pay = out;
      }
    });
  }

  Future<void> _submit(ProTexts tx) async {
    setState(() {
      _busy = true;
      _error = '';
    });
    final err = await context.read<ProProvider>().submitPaymentReference(_pay!['payment_id'].toString(), _ref.text.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (err == null) {
        _done = true;
      } else {
        _error = tx.payError;
      }
    });
  }

  Future<void> _launch(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final tx = ProTexts.of(context);
    if (!_open) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton(onPressed: _openPanel, child: Text(tx.payTitle, textAlign: TextAlign.center)),
        ),
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: DbColors.of(context).borderStrong, width: 2),
        borderRadius: BorderRadius.circular(16),
        color: Theme.of(context).colorScheme.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tx.payTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (_done)
            Text(tx.paySent, style: TextStyle(color: DbColors.of(context).success, fontWeight: FontWeight.w700))
          else if (_pay == null)
            ..._methodList(tx)
          else
            ..._payDetails(tx),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error, style: TextStyle(color: DbColors.of(context).danger, fontWeight: FontWeight.w700)),
            ),
          if (_contact != null)
            TextButton.icon(
              onPressed: () => _launch('https://wa.me/$_contact'),
              icon: const Icon(LucideIcons.messageCircle, size: 18),
              label: Text(tx.payTalk),
            ),
        ],
      ),
    );
  }

  List<Widget> _methodList(ProTexts tx) {
    if (_methods == null) return [const DbFormShimmer(fields: 2)];
    if (_methods!.isEmpty) return [Text(tx.payNone)];
    return [
      Text(tx.payPick),
      const SizedBox(height: 8),
      for (final m in _methods!)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _busy ? null : () => _start(tx, m),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  (tx.ar && (m['name_ar']?.toString().isNotEmpty ?? false)) ? m['name_ar'].toString() : m['name_en'].toString(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _payDetails(ProTexts tx) {
    final pay = _pay!;
    final method = Map<String, dynamic>.from(pay['method'] as Map);
    final amount = (pay['amount'] as num).toDouble();
    final account = method['account_number']?.toString() ?? '';
    final holder = method['account_name']?.toString() ?? '';
    final instr = (tx.ar && (method['instructions_ar']?.toString().isNotEmpty ?? false))
        ? method['instructions_ar'].toString()
        : (method['instructions_en']?.toString() ?? '');
    final wa = pay['whatsapp_url']?.toString();
    final isWhatsApp = method['kind'] == 'whatsapp';
    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: DbColors.of(context).primarySubtle, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tx.payAmount, style: const TextStyle(fontSize: 12)),
            Text('${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 2)} ${pay['currency']}',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: DbColors.of(context).text)),
          ],
        ),
      ),
      if (account.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text(tx.paySendTo, style: const TextStyle(fontSize: 12)),
        Row(
          children: [
            Flexible(child: SelectableText(account, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
            IconButton(
              icon: const Icon(LucideIcons.copy, size: 18),
              onPressed: () => Clipboard.setData(ClipboardData(text: account)),
            ),
          ],
        ),
        if (holder.isNotEmpty) Text('${tx.payHolder}: $holder'),
      ],
      if (instr.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(instr)),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SelectableText('${tx.payCode}: ${pay['payment_id']}', style: const TextStyle(fontSize: 12)),
      ),
      if (wa != null && wa.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: DbColors.of(context).primary),
              onPressed: () => _launch(wa),
              icon: const Icon(LucideIcons.messageCircle),
              label: Text(tx.payWhatsApp),
            ),
          ),
        ),
      if (!isWhatsApp) ...[
        const SizedBox(height: 10),
        TextField(
          controller: _ref,
          decoration: InputDecoration(labelText: tx.payRef, border: const OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: (_busy || _ref.text.trim().length < 3) ? null : () => _submit(tx),
            child: Text(tx.paySubmit),
          ),
        ),
      ],
      TextButton(
        onPressed: () => setState(() {
          _pay = null;
          _ref.clear();
        }),
        child: Text(tx.payBack),
      ),
    ];
  }
}
