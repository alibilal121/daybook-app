import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import '../models/payment.dart';

class PaymentProvider extends ChangeNotifier {
  PaymentProvider(this._api);
  final ApiClient _api;

  List<Order> _orders = [];
  bool _loading = false;
  String? _error;

  List<Order> get orders => List.unmodifiable(_orders);
  bool get loading => _loading;
  String? get error => _error;

  /// Load the user's purchase history.
  Future<void> loadOrders() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.get('/payments/my-orders');
      final raw = res.data;
      final list = raw is List ? raw : (raw?['orders'] ?? []);
      _orders = list
          .map((j) => Order.fromJson(Map<String, dynamic>.from(j as Map)))
          .toList();
    } catch (e) {
      _error = e.toString();
      debugPrint('loadOrders: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Check whether the user already has access to a course.
  Future<bool> hasAccess(String courseId) async {
    try {
      final r = await _api.get('/payments/access/$courseId');
      return r.data?['has_access'] == true ||
          r.data?['access'] == true ||
          r.data?['granted'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Start a Stripe checkout for a course.
  /// Returns the Stripe URL to open in a browser, or null on failure.
  Future<String?> startCheckout({
    required String courseId,
    String? successUrl,
    String? cancelUrl,
  }) async {
    try {
      final r = await _api.post('/payments/checkout', data: {
        'course_id': courseId,
        if (successUrl != null) 'success_url': successUrl,
        if (cancelUrl != null) 'cancel_url': cancelUrl,
      });
      final url = r.data?['checkout_url'] ?? r.data?['url'];
      return url?.toString();
    } catch (e) {
      debugPrint('startCheckout: $e');
      return null;
    }
  }
}
