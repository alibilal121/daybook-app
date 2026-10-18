import '../../widgets/db/db.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/pro_provider.dart';
import 'pro_texts.dart';

/// Ask for a refund of the Pro membership. One open request at a time; the
/// admin decides in the admin panel (Payments → Pro refunds).
class RefundRequestScreen extends StatefulWidget {
  const RefundRequestScreen({super.key});
  @override
  State<RefundRequestScreen> createState() => _RefundRequestScreenState();
}

class _RefundRequestScreenState extends State<RefundRequestScreen> {
  final _reason = TextEditingController();
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<ProProvider>().loadRefund();
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _snack(String m, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(m),
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
    ));
  }

  Future<void> _submit(ProTexts tx) async {
    if (_reason.text.trim().isEmpty) {
      _snack(tx.refundNeedReason, error: true);
      return;
    }
    setState(() => _sending = true);
    final err = await context.read<ProProvider>().submitRefund(_reason.text.trim());
    if (!mounted) return;
    setState(() => _sending = false);
    if (err == null) {
      _snack(tx.refundSent);
      _reason.clear();
    } else if (err != 'PENDING') {
      _snack(tx.payError, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = ProTexts.of(context);
    final t = Theme.of(context);
    final req = context.watch<ProProvider>().refund;
    final status = req?['status']?.toString();

    return Scaffold(
      backgroundColor: t.colorScheme.surfaceContainerLowest,
      appBar: AppBar(title: Text(tx.refundTitle), elevation: 0),
      body: _loading
          ? const DbFormShimmer()
          : status == 'pending'
              ? _status(tx, LucideIcons.hourglass, tx.refundPending, tx.refundPendingDesc)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (status == 'approved' || status == 'rejected')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: (status == 'approved' ? DbColors.of(context).success : t.colorScheme.error).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(status == 'approved' ? tx.refundApproved : tx.refundRejected,
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            if ((req?['admin_note'] ?? '').toString().isNotEmpty) Text(req!['admin_note'].toString()),
                          ]),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: t.colorScheme.primaryContainer.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(children: [
                        Icon(LucideIcons.info, size: 32, color: t.colorScheme.primary),
                        const SizedBox(height: 8),
                        Text(tx.refundInfoTitle, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(tx.refundInfo,
                            textAlign: TextAlign.center,
                            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurface.withValues(alpha: 0.7))),
                      ]),
                    ),
                    const SizedBox(height: 24),
                    Text(tx.refundReason, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: t.dividerColor.withValues(alpha: 0.2)),
                      ),
                      child: TextField(
                        controller: _reason,
                        maxLines: 5,
                        maxLength: 500,
                        decoration: InputDecoration(
                          hintText: tx.refundHint,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: _sending ? null : () => _submit(tx),
                        child: _sending
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                            : Text(tx.refundSubmit, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(tx.refundNote,
                          textAlign: TextAlign.center,
                          style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurface.withValues(alpha: 0.5), fontStyle: FontStyle.italic)),
                    ),
                  ],
                ),
    );
  }

  Widget _status(ProTexts tx, IconData icon, String title, String body) {
    final t = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: t.colorScheme.primaryContainer.withValues(alpha: 0.3), shape: BoxShape.circle),
            child: Icon(icon, size: 64, color: t.colorScheme.primary),
          ),
          const SizedBox(height: 24),
          Text(title, textAlign: TextAlign.center, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Text(body, textAlign: TextAlign.center, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurface.withValues(alpha: 0.7))),
          const SizedBox(height: 32),
          OutlinedButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(tx.back)),
        ]),
      ),
    );
  }
}
