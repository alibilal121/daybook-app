import 'package:daybook_app/core/config/app_config.dart';
import '../../core/api/api_client.dart';

class MarketplaceApi {
  MarketplaceApi(this._api);
  final ApiClient _api;

  static const _base = '${AppConfig.apiOrigin}/api';

  static String absoluteUrl(String? u) {
    if (u == null || u.isEmpty) return '';
    final url = u.startsWith('http') ? u : '$_base$u';
    // Uploaded files are public at /media/... The same file under /api/media/...
    // answers 401 (it is behind the login) and an image widget cannot send one,
    // so book covers showed a red cross with "HTTP request failed, 401".
    return url.replaceFirst('/api/media/', '/media/');
  }

  Future<Map<String, dynamic>> listBooks({
    int page = 1,
    int limit = 20,
    String? gradeId,
    String? subjectId,
    String? search,
    bool featuredOnly = false,
  }) async {
    final buf = <String>['page=$page', 'limit=$limit'];
    if (gradeId != null) buf.add('grade_id=$gradeId');
    if (subjectId != null) buf.add('subject_id=$subjectId');
    if (search != null && search.isNotEmpty) {
      buf.add('search=${Uri.encodeComponent(search)}');
    }
    if (featuredOnly) buf.add('featured=1');

    final r = await _api.get('/marketplace/books?${buf.join('&')}');
    final d = r.data;
    final raw = d is Map ? (d['books'] ?? d['data'] ?? []) : d;
    final books = (raw as List).cast<Map<String, dynamic>>();
    return {
      'books': books,
      'total': d is Map ? (d['total'] ?? books.length) : books.length,
      'page': page,
    };
  }

  /// Curated, published books for the Home discovery shelf.
  /// The API returns a list (not the paginated /books response).
  Future<List<Map<String, dynamic>>> featuredBooks({int limit = 6}) async {
    final r = await _api.get('/marketplace/books/featured?limit=$limit');
    final raw = r.data is List ? r.data as List : const [];
    return raw
        .whereType<Map>()
        .map((b) => Map<String, dynamic>.from(b))
        .toList();
  }

  Future<Map<String, dynamic>> getBook(String id) async {
    final r = await _api.get('/marketplace/books/$id');
    final d = r.data is Map
        ? Map<String, dynamic>.from(r.data as Map)
        : <String, dynamic>{};
    return d['book'] is Map ? Map<String, dynamic>.from(d['book'] as Map) : d;
  }

  Future<List<Map<String, dynamic>>> myPurchases() async {
    final r = await _api.get('/marketplace/my-purchases');
    final raw = r.data is Map
        ? (r.data['books'] ?? r.data['purchases'] ?? r.data['data'] ?? [])
        : r.data;
    return (raw as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> wishlist() async {
    final r = await _api.get('/marketplace/wishlist');
    final raw =
        r.data is Map ? (r.data['books'] ?? r.data['data'] ?? []) : r.data;
    return (raw as List).cast<Map<String, dynamic>>();
  }

  /// Matches the marketplace routes on the server (book-scoped actions).
  Future<void> addToWishlist(String bookId) async {
    await _api
        .post('/marketplace/books/${Uri.encodeComponent(bookId)}/wishlist');
  }

  Future<void> removeFromWishlist(String bookId) async {
    await _api
        .delete('/marketplace/books/${Uri.encodeComponent(bookId)}/wishlist');
  }

  /// Free books are granted immediately by checkout and appear in My Library.
  /// Paid books must go through a platform-compliant purchase flow.
  Future<Map<String, dynamic>> checkoutBook(String bookId) async {
    final r = await _api.post(
      '/marketplace/books/${Uri.encodeComponent(bookId)}/checkout',
    );
    return r.data is Map
        ? Map<String, dynamic>.from(r.data as Map)
        : <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> categories() async {
    try {
      final r = await _api.get('/marketplace/categories');
      final raw = r.data is Map
          ? (r.data['categories'] ?? r.data['data'] ?? [])
          : r.data;
      return (raw as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> teachers() async {
    try {
      final r = await _api.get('/marketplace/teachers');
      final raw =
          r.data is Map ? (r.data['teachers'] ?? r.data['data'] ?? []) : r.data;
      return (raw as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getTeacher(String id) async {
    final r = await _api.get('/marketplace/teachers/$id');
    final d = r.data is Map
        ? Map<String, dynamic>.from(r.data as Map)
        : <String, dynamic>{};
    return d['teacher'] is Map
        ? Map<String, dynamic>.from(d['teacher'] as Map)
        : d;
  }

  Future<List<Map<String, dynamic>>> bundles() async {
    try {
      final r = await _api.get('/marketplace/bundles');
      final raw =
          r.data is Map ? (r.data['bundles'] ?? r.data['data'] ?? []) : r.data;
      return (raw as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getBundle(String id) async {
    final r = await _api.get('/marketplace/bundles/$id');
    final d = r.data is Map
        ? Map<String, dynamic>.from(r.data as Map)
        : <String, dynamic>{};
    return d['bundle'] is Map
        ? Map<String, dynamic>.from(d['bundle'] as Map)
        : d;
  }

  /// Picks the right display field for a book given the current lang.
  static String localized(Map<String, dynamic> m, String key, String lang) {
    final suffix = (lang == 'ar' || lang == 'ku') ? '_ar' : '_en';
    return (m['$key$suffix'] ?? m['${key}_en'] ?? m[key] ?? '').toString();
  }

  /// An explicit free flag is authoritative. Zero-priced premium titles
  /// are Pro-only and must not accidentally be granted as free books.
  static bool isFree(Map<String, dynamic> b) {
    if (b.containsKey('is_free')) {
      final flag = b['is_free'];
      return flag == true || flag == 1 || flag == '1';
    }
    final price = b['price'];
    return price == null || (double.tryParse('$price') ?? 0) <= 0;
  }

  static String priceLabel(Map<String, dynamic> b) {
    if (isFree(b)) return '';
    final price = double.tryParse('${b['price']}') ?? 0;
    if (price <= 0) return 'Pro';
    return '${b['price']} ${b['currency'] ?? ''}'.trim();
  }
}
