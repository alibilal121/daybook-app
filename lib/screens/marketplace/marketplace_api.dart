import '../../core/api/api_client.dart';

class MarketplaceApi {
  MarketplaceApi(this._api);
  final ApiClient _api;

  static const _base = 'https://realtime.erydu.com/api';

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

  Future<Map<String, dynamic>> getBook(String id) async {
    final r = await _api.get('/marketplace/books/$id');
    final d = r.data is Map
        ? Map<String, dynamic>.from(r.data as Map)
        : <String, dynamic>{};
    return d['book'] is Map
        ? Map<String, dynamic>.from(d['book'] as Map)
        : d;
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
    final raw = r.data is Map
        ? (r.data['books'] ?? r.data['data'] ?? [])
        : r.data;
    return (raw as List).cast<Map<String, dynamic>>();
  }

  Future<void> addToWishlist(String bookId) async {
    await _api.post('/marketplace/wishlist', data: {'book_id': bookId});
  }

  Future<void> removeFromWishlist(String bookId) async {
    await _api.delete('/marketplace/wishlist/$bookId');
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
      final raw = r.data is Map
          ? (r.data['teachers'] ?? r.data['data'] ?? [])
          : r.data;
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
      final raw = r.data is Map
          ? (r.data['bundles'] ?? r.data['data'] ?? [])
          : r.data;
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

  static bool isFree(Map<String, dynamic> b) {
    if (b['is_free'] == 1 || b['is_free'] == true) return true;
    final p = b['price'];
    if (p == null) return true;
    return double.tryParse(p.toString()) == 0;
  }

  static String priceLabel(Map<String, dynamic> b) {
    if (isFree(b)) return '';
    return '${b['price']} ${b['currency'] ?? ''}'.trim();
  }
}
