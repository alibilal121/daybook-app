library;

/// Payment models — matches the course-purchase backend.
///
/// Backend:
///   POST /payments/checkout
///   GET  /payments/my-orders
///   GET  /payments/access/:courseId

class Order {
  Order({
    required this.id,
    required this.courseId,
    this.courseTitle,
    this.amountCents = 0,
    this.currency = 'USD',
    this.status = 'pending',
    this.createdAt,
    this.paidAt,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: (j['id'] ?? 0).toString(),
        courseId: (j['course_id'] ?? j['courseId'] ?? '').toString(),
        courseTitle: (j['course_title'] ?? j['courseTitle'])?.toString(),
        amountCents: (j['amount_cents'] as num?)?.toInt() ??
            ((j['amount'] as num?)?.toInt() ?? 0),
        currency: (j['currency'] ?? 'USD').toString(),
        status: (j['status'] ?? 'pending').toString(),
        createdAt: j['created_at'] != null
            ? DateTime.tryParse(j['created_at'].toString())
            : null,
        paidAt: j['paid_at'] != null
            ? DateTime.tryParse(j['paid_at'].toString())
            : null,
      );

  final String id;
  final String courseId;
  final String? courseTitle;
  final int amountCents;
  final String currency;
  final String status; // pending | paid | refunded | failed
  final DateTime? createdAt;
  final DateTime? paidAt;

  String get amountLabel =>
      '${(amountCents / 100).toStringAsFixed(2)} $currency';

  bool get isPaid => status == 'paid';
  bool get isPending => status == 'pending';
}
