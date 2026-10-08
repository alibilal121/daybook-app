import 'package:flutter/foundation.dart';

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
  });

  final String code;
  final String nameEn;
  final String nameAr;
  final String descriptionEn;
  final String descriptionAr;
  final double price;
  final String currency;
  final String interval; // month | year

  factory ProPlan.fromJson(Map<String, dynamic> j) => ProPlan(
        code: j['code']?.toString() ?? '',
        nameEn: j['name_en']?.toString() ?? '',
        nameAr: j['name_ar']?.toString() ?? '',
        descriptionEn: j['description_en']?.toString() ?? '',
        descriptionAr: j['description_ar']?.toString() ?? '',
        price: double.tryParse(j['price']?.toString() ?? '') ?? 0,
        currency: j['currency']?.toString() ?? 'USD',
        interval: j['billing_interval']?.toString() ?? 'month',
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
}
