import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/pro_provider.dart';
import 'manual_pay_panel.dart';
import 'pro_members_strip.dart';
import 'pro_texts.dart';
import 'refund_request_screen.dart';

/// Erydu Pro: gradient header with pill tabs (Upgrade, Pro members, Manage),
/// rounded plan cards, active-plan card and refund request. Same behaviour as
/// the web /pro page; payment is unchanged (Stripe in the browser or an Iraqi
/// transfer), so no store billing is involved here.
class ProScreen extends StatefulWidget {
  const ProScreen({super.key});
  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> with TickerProviderStateMixin {
  String _busy = '';
  String _error = '';
  TabController? _tabs;
  int _tabCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = context.read<ProProvider>();
      await p.load();
      p.initApple();
      p.loadMembers();
      p.loadRefund();
    });
  }

  @override
  void dispose() {
    _tabs?.dispose();
    super.dispose();
  }

  void _ensureTabs(int count) {
    if (_tabs != null && _tabCount == count) return;
    final old = _tabs?.index ?? 0;
    _tabs?.dispose();
    _tabCount = count;
    _tabs = TabController(length: count, vsync: this, initialIndex: old < count ? old : 0);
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

  static const _planColors = [Color(0xFFFFB300), Color(0xFFFF3D00), Color(0xFFD500F9), Color(0xFF00E676)];

  @override
  Widget build(BuildContext context) {
    final tx = ProTexts.of(context);
    final p = context.watch<ProProvider>();
    final cs = Theme.of(context).colorScheme;
    _ensureTabs(p.isPro ? 3 : 2);

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Column(
        children: [
          _Header(tx: tx, tabs: _tabs!, isPro: p.isPro),
          Expanded(
            child: p.loading && p.plans.isEmpty && !p.isPro
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _scroll(_upgradeTab(p, tx)),
                      _scroll(_membersTab(p, tx)),
                      if (p.isPro) _scroll(_manageTab(p, tx)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _scroll(Widget child) => SingleChildScrollView(physics: const BouncingScrollPhysics(), child: child);

  // ── Upgrade tab ────────────────────────────────────────────────────────
  Widget _upgradeTab(ProProvider p, ProTexts tx) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 4),
          child: Text(tx.unlock, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(tx.subtitle, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
        ),
        if (p.showsCounter)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 4),
            child: Text(tx.usedToday(p.dailyUsed, p.dailyLimit), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        if (p.plans.isEmpty)
          Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(tx.none))),
        for (var i = 0; i < p.plans.length; i++)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _planCard(p, p.plans[i], _planColors[i % _planColors.length], tx),
          ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(child: Text(_error, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700))),
          ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _planCard(ProProvider p, ProPlan plan, Color color, ProTexts tx) {
    final t = Theme.of(context);
    final isCurrent = p.isPro && p.planCode == plan.code;
    final name = tx.ar && plan.nameAr.isNotEmpty ? plan.nameAr : plan.nameEn;
    final desc = tx.ar && plan.descriptionAr.isNotEmpty ? plan.descriptionAr : plan.descriptionEn;
    final price = groupThousands(plan.price.toStringAsFixed(plan.price % 1 == 0 ? 0 : 2));
    final canBuy = !p.isPro;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutQuart,
      decoration: BoxDecoration(
        color: isCurrent ? color.withValues(alpha: 0.05) : t.colorScheme.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: isCurrent ? color : t.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: isCurrent ? 2 : 1,
        ),
        boxShadow: [
          if (isCurrent) BoxShadow(color: color.withValues(alpha: 0.15), blurRadius: 24, offset: const Offset(0, 8)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(100)),
                  child: Text(name,
                      overflow: TextOverflow.ellipsis,
                      style: t.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w800)),
                ),
              ),
              if (isCurrent)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(100)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.check_circle_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(tx.current, style: t.textTheme.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(ProProvider.isIos && plan.appleProductId != null && p.appleProducts[plan.appleProductId!] != null
                      ? p.appleProducts[plan.appleProductId!]!.price
                      : '$price ${plan.currency}',
                  style: t.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1, fontSize: 30)),
              const SizedBox(width: 6),
              Text('/ ${plan.interval == 'year' ? tx.year : tx.month}',
                  style: t.textTheme.titleMedium?.copyWith(color: t.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
            ],
          ),
          if (!plan.stripeOk)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(tx.oneYear, style: t.textTheme.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
            ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(desc, style: t.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
          ],
          const SizedBox(height: 20),
          if (canBuy && ProProvider.isIos) ...[
            _appleBuy(p, plan, color, tx),
          ] else if (canBuy) ...[
            if (plan.stripeOk) Container(
              height: 56,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: _busy.isNotEmpty ? null : () => _open(() => p.startCheckout(plan.code), plan.code, tx),
                  child: Center(
                    child: _busy == plan.code
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : Text(tx.subscribe, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
              ),
            ),
            ManualPayPanel(item: {'plan_code': plan.code}),
          ] else
            Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: t.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(28)),
              child: Text(isCurrent ? tx.currentPlan : tx.youArePro,
                  style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: t.colorScheme.onSurfaceVariant)),
            ),
        ],
      ),
    );
  }

  Widget _appleBuy(ProProvider p, ProPlan plan, Color color, ProTexts tx) {
    final t = Theme.of(context);
    final ready = plan.appleProductId != null && p.appleProducts[plan.appleProductId!] != null;
    if (!ready) {
      return Text(tx.appleNotReady, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant));
    }
    return Column(
      children: [
        Container(
          height: 56,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: p.appleBusy ? null : () => p.buyApple(plan),
              child: Center(
                child: p.appleBusy
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(tx.appleBuy, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ),
          ),
        ),
        TextButton(onPressed: p.appleBusy ? null : p.restoreApple, child: Text(tx.appleRestore)),
        if (p.appleError.isNotEmpty)
          Text(tx.appleFailed, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
      ],
    );
  }

  // ── Members tab ────────────────────────────────────────────────────────
  Widget _membersTab(ProProvider p, ProTexts tx) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          child: Text(tx.tabMembers, style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        ),
        const ProMembersStrip(),
      ],
    );
  }

  // ── Manage tab ─────────────────────────────────────────────────────────
  Widget _manageTab(ProProvider p, ProTexts tx) {
    final t = Theme.of(context);
    final color = t.colorScheme.primary;
    final name = tx.ar && p.planNameAr.isNotEmpty ? p.planNameAr : (p.planNameEn.isNotEmpty ? p.planNameEn : tx.title);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, Color.lerp(color, Colors.black, 0.2) ?? color],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(32),
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                    child: const Icon(Icons.auto_awesome_rounded, size: 28, color: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tx.activePlan,
                          style: t.textTheme.labelMedium?.copyWith(color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      Text(name, style: t.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                ]),
                if (p.periodEnd != null) ...[
                  const SizedBox(height: 16),
                  Text(p.cancelAtPeriodEnd ? tx.endsOn(_date(p.periodEnd!)) : tx.proUntil(_date(p.periodEnd!)),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ],
                if (p.pastDue)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(tx.pastDue, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                if (p.features.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(24)),
                    child: Column(
                      children: [
                        for (final f in p.features.take(5))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              const Icon(Icons.check_circle_rounded, size: 18, color: Colors.white),
                              const SizedBox(width: 10),
                              Expanded(child: Text(f, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                            ]),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(tx.quickActions, style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: t.colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: t.colorScheme.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: SwitchListTile(
              value: p.showPublic,
              onChanged: (v) => p.setShowPublic(v),
              title: Text(tx.showMe, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(tx.showMeHint),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
          ),
          const SizedBox(height: 12),
          if (p.source == 'stripe' && !ProProvider.isIos)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.credit_card_rounded),
                  style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
                  onPressed: _busy.isNotEmpty ? null : () => _open(p.openPortal, 'portal', tx),
                  label: Text(tx.manage),
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              icon: const Icon(Icons.currency_exchange_rounded),
              style: FilledButton.styleFrom(
                backgroundColor: t.colorScheme.errorContainer,
                foregroundColor: t.colorScheme.error,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              ),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RefundRequestScreen())),
              label: Text(tx.requestRefund, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

/// Gradient app bar with the white pill tab bar.
class _Header extends StatelessWidget {
  const _Header({required this.tx, required this.tabs, required this.isPro});
  final ProTexts tx;
  final TabController tabs;
  final bool isPro;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final main = t.colorScheme.primary;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [main, Color.lerp(main, Colors.black, 0.25) ?? main],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(tx.title,
                        textAlign: TextAlign.center,
                        style: t.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(30)),
                child: TabBar(
                  controller: tabs,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  dividerColor: Colors.transparent,
                  labelColor: main,
                  unselectedLabelColor: Colors.white.withValues(alpha: 0.8),
                  labelStyle: t.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                  splashBorderRadius: BorderRadius.circular(30),
                  tabs: [
                    Tab(text: tx.tabUpgrade),
                    Tab(text: tx.tabMembers),
                    if (isPro) Tab(text: tx.tabManage),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// 20000 -> 20,000 (same as the website's price format).
String groupThousands(String number) {
  final parts = number.split('.');
  final whole = parts.first.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return parts.length > 1 ? '$whole.${parts[1]}' : whole;
}
