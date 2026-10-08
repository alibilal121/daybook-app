import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';

import '../core/api/api_client.dart';

/// One Pro plan as the API returns it (GET /subscriptions/plans).
class ProPlan {
  ProPlan({
    required this.code,
    required this.nameEn,
    required this.nameAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.price,
    required this.currency,
    required this.interval,
    this.stripeOk = true,
    this.appleProductId,
  });

  final String code;
  final String nameEn;
  final String nameAr;
  final String descriptionEn;
  final String descriptionAr;
  final double price;
  final String currency;
  final String interval; // month | year
  final String? appleProductId; // set when Apple purchases are on for this plan
  final bool stripeOk; // false for Iraqi dinar plans (paid by transfer, one payment)

  factory ProPlan.fromJson(Map<String, dynamic> j) => ProPlan(
        code: j['code']?.toString() ?? '',
        nameEn: j['name_en']?.toString() ?? '',
        nameAr: j['name_ar']?.toString() ?? '',
        descriptionEn: j['description_en']?.toString() ?? '',
        descriptionAr: j['description_ar']?.toString() ?? '',
        price: double.tryParse(j['price']?.toString() ?? '') ?? 0,
        currency: j['currency']?.toString() ?? 'USD',
        interval: j['billing_interval']?.toString() ?? 'month',
        stripeOk: j['stripe_ok'] != false,
        appleProductId: j['apple_product_id']?.toString(),
      );
}

/// Pro status, today's free-lesson counter and the plan list. Mirrors the web
/// Pro page: one server answer (GET /subscriptions/me) drives every screen.
class ProProvider extends ChangeNotifier {
  ProProvider(this._api);
  final ApiClient _api;

  bool loading = false;
  bool isPro = false;
  bool pastDue = false;
  bool cancelAtPeriodEnd = false;
  String? source;
  DateTime? periodEnd;
  int dailyLimit = 0; // 0 = no limit
  int dailyUsed = 0;
  bool dailyUnlimited = true;
  DateTime? resetsAt;
  List<ProPlan> plans = [];
  String? planCode;
  String planNameEn = '';
  String planNameAr = '';
  List<String> features = [];

  // Pro members strip (opt-in) and my refund request.
  List<Map<String, dynamic>> members = [];
  bool showPublic = false;
  Map<String, dynamic>? refund; // latest request: {status, reason, admin_note}

  /// True when the free plan shows a lesson counter.
  bool get showsCounter => !isPro && !dailyUnlimited && dailyLimit > 0;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      final me = await _api.get('/subscriptions/me');
      final d = me.data is Map ? Map<String, dynamic>.from(me.data as Map) : <String, dynamic>{};
      isPro = d['is_pro'] == true;
      pastDue = d['past_due'] == true;
      cancelAtPeriodEnd = d['cancel_at_period_end'] == true;
      source = d['source']?.toString();
      planCode = d['plan_code']?.toString();
      planNameEn = d['plan_name_en']?.toString() ?? '';
      planNameAr = d['plan_name_ar']?.toString() ?? '';
      features = (d['features'] is List) ? (d['features'] as List).map((e) => e.toString()).toList() : [];
      periodEnd = DateTime.tryParse(d['current_period_end']?.toString() ?? '')?.toLocal();
      final daily = d['daily'] is Map ? Map<String, dynamic>.from(d['daily'] as Map) : <String, dynamic>{};
      dailyLimit = (daily['limit'] as num?)?.toInt() ?? 0;
      dailyUsed = (daily['used'] as num?)?.toInt() ?? 0;
      dailyUnlimited = daily['unlimited'] != false;
      resetsAt = DateTime.tryParse(daily['resets_at']?.toString() ?? '')?.toLocal();
    } catch (e) {
      debugPrint('ProProvider.load me: $e');
    }
    try {
      final p = await _api.get('/subscriptions/plans');
      final list = p.data is Map ? (p.data['plans'] as List? ?? []) : <dynamic>[];
      plans = list.map((j) => ProPlan.fromJson(Map<String, dynamic>.from(j as Map))).toList();
    } catch (e) {
      debugPrint('ProProvider.load plans: $e');
    }
    loading = false;
    notifyListeners();
  }

  /// Returns the Stripe Checkout URL to open in the browser, or null on failure.
  Future<String?> startCheckout(String planCode) async {
    try {
      final r = await _api.post('/subscriptions/checkout', data: {'plan_code': planCode});
      return r.data?['url']?.toString();
    } catch (e) {
      debugPrint('ProProvider.startCheckout: $e');
      return null;
    }
  }

  /// Stripe billing portal (cancel, change card, invoices).
  Future<String?> openPortal() async {
    try {
      final r = await _api.post('/subscriptions/portal', data: {});
      return r.data?['url']?.toString();
    } catch (e) {
      debugPrint('ProProvider.openPortal: $e');
      return null;
    }
  }
  // ── Pay by transfer: Iraqi wallets, bank, cash, WhatsApp ──────────────

  /// Payment methods the owner switched on in the admin panel.
  Future<List<Map<String, dynamic>>> loadPayMethods() async {
    try {
      final r = await _api.get('/payment-methods');
      final list = r.data is List ? r.data as List : <dynamic>[];
      return list.map((j) => Map<String, dynamic>.from(j as Map)).toList();
    } catch (e) {
      debugPrint('ProProvider.loadPayMethods: $e');
      return [];
    }
  }

  /// WhatsApp number for "talk to us" (digits with country code), or null.
  Future<String?> loadWhatsAppContact() async {
    try {
      final r = await _api.get('/payment-methods/contact');
      return r.data is Map ? r.data['number']?.toString() : null;
    } catch (e) {
      return null;
    }
  }

  /// Starts a transfer payment for [item] (for example {'plan_code': 'pro-month'}).
  /// Returns the amount, account number, instructions and WhatsApp link, or null on failure.
  Future<Map<String, dynamic>?> startManualPayment(Map<String, dynamic> item, String methodCode) async {
    try {
      final r = await _api.post('/payment-methods/start', data: {...item, 'method_code': methodCode});
      return r.data is Map ? Map<String, dynamic>.from(r.data as Map) : null;
    } catch (e) {
      debugPrint('ProProvider.startManualPayment: $e');
      return null;
    }
  }

  /// Sends the transfer number for review. Returns an error message, or null when it worked.
  Future<String?> submitPaymentReference(String paymentId, String reference) async {
    try {
      await _api.post('/payment-methods/$paymentId/reference', data: {'reference': reference});
      return null;
    } catch (e) {
      debugPrint('ProProvider.submitPaymentReference: $e');
      return e.toString();
    }
  }

  // ── Pro members, visibility and refunds ──────────────────────────────

  Future<void> loadMembers() async {
    try {
      final r = await _api.get('/subscriptions/members');
      final list = r.data is Map ? (r.data['members'] as List? ?? []) : <dynamic>[];
      members = list.map((j) => Map<String, dynamic>.from(j as Map)).toList();
      final me = await _api.get('/subscriptions/me/public');
      showPublic = me.data is Map && me.data['show_public'] == true;
    } catch (e) {
      debugPrint('ProProvider.loadMembers: $e');
    }
    notifyListeners();
  }

  Future<void> setShowPublic(bool v) async {
    final old = showPublic;
    showPublic = v;
    notifyListeners();
    try {
      await _api.put('/subscriptions/me/public', data: {'show_public': v});
      await loadMembers();
    } catch (e) {
      debugPrint('ProProvider.setShowPublic: $e');
      showPublic = old;
      notifyListeners();
    }
  }

  Future<void> loadRefund() async {
    try {
      final r = await _api.get('/subscriptions/refund');
      refund = r.data is Map && r.data['request'] is Map ? Map<String, dynamic>.from(r.data['request'] as Map) : null;
    } catch (e) {
      debugPrint('ProProvider.loadRefund: $e');
    }
    notifyListeners();
  }

  /// Returns null when sent, otherwise 'PENDING' (one already open) or an error text.
  Future<String?> submitRefund(String reason) async {
    try {
      await _api.post('/subscriptions/refund', data: {'reason': reason});
      await loadRefund();
      return null;
    } catch (e) {
      debugPrint('ProProvider.submitRefund: $e');
      return e.toString().contains('409') ? 'PENDING' : e.toString();
    }
  }

  // ── Apple in-app purchase (iPhone only) ──────────────────────────────
  // iPhone sells Pro with Apple's own purchase. Web and Iraqi-transfer payments are not
  // offered or linked in the iPhone app (App Store rules); a membership bought on the
  // website still works here because the status comes from our server.

  static bool get isIos => !kIsWeb && Platform.isIOS;

  Map<String, ProductDetails> appleProducts = {};
  bool appleBusy = false;
  String appleError = '';
  StreamSubscription<List<PurchaseDetails>>? _appleSub;

  /// Loads Apple prices for the plans that have a product id. Call after [load].
  Future<void> initApple() async {
    if (!isIos) return;
    try {
      InAppPurchaseStoreKitPlatform.enableStoreKit2();
      final iap = InAppPurchase.instance;
      if (!await iap.isAvailable()) return;
      _appleSub ??= iap.purchaseStream.listen(_onApplePurchases, onError: (e) {
        appleError = e.toString();
        appleBusy = false;
        notifyListeners();
      });
      final ids = plans.map((p) => p.appleProductId).whereType<String>().toSet();
      if (ids.isEmpty) return;
      final r = await iap.queryProductDetails(ids);
      appleProducts = {for (final d in r.productDetails) d.id: d};
      notifyListeners();
    } catch (e) {
      debugPrint('ProProvider.initApple: $e');
    }
  }

  Future<void> buyApple(ProPlan plan) async {
    final d = plan.appleProductId == null ? null : appleProducts[plan.appleProductId!];
    if (d == null) return;
    appleBusy = true;
    appleError = '';
    notifyListeners();
    try {
      await InAppPurchase.instance.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: d));
    } catch (e) {
      appleBusy = false;
      appleError = e.toString();
      notifyListeners();
    }
  }

  Future<void> restoreApple() async {
    appleBusy = true;
    appleError = '';
    notifyListeners();
    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (e) {
      appleBusy = false;
      appleError = e.toString();
      notifyListeners();
    }
    // The stream callback ends the busy state; make sure it cannot spin forever.
    Future.delayed(const Duration(seconds: 15), () {
      if (appleBusy) {
        appleBusy = false;
        notifyListeners();
      }
    });
  }

  Future<void> _onApplePurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) {
        try {
          await _api.post('/subscriptions/apple/transaction', data: {'signed_transaction': p.verificationData.serverVerificationData});
          await load();
        } catch (e) {
          debugPrint('ProProvider apple claim: $e');
          appleError = 'verify';
        }
      } else if (p.status == PurchaseStatus.error) {
        appleError = p.error?.message ?? 'error';
      }
      if (p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
    }
    appleBusy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _appleSub?.cancel();
    super.dispose();
  }
}
