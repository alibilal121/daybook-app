import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';

class LegalPageMeta {
  LegalPageMeta({
    required this.slug,
    this.titleEn,
    this.titleAr,
    this.category,
    this.sortOrder = 0,
  });

  final String slug;
  final String? titleEn;
  final String? titleAr;
  final String? category;
  final int sortOrder;

  factory LegalPageMeta.fromJson(Map<String, dynamic> json) => LegalPageMeta(
        slug: json['slug']?.toString() ?? '',
        titleEn: json['title_en']?.toString(),
        titleAr: json['title_ar']?.toString(),
        category: json['category']?.toString(),
        sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      );

  String title(String lang) {
    if (lang == 'ar') return titleAr ?? titleEn ?? slug;
    return titleEn ?? titleAr ?? slug;
  }
}

class LegalPage extends LegalPageMeta {
  LegalPage({
    required super.slug,
    super.titleEn,
    super.titleAr,
    super.category,
    super.sortOrder,
    this.bodyEn,
    this.bodyAr,
    this.updatedAt,
  });

  final String? bodyEn;
  final String? bodyAr;
  final DateTime? updatedAt;

  factory LegalPage.fromJson(Map<String, dynamic> json) {
    final meta = LegalPageMeta.fromJson(json);
    return LegalPage(
      slug: meta.slug,
      titleEn: meta.titleEn,
      titleAr: meta.titleAr,
      category: meta.category,
      sortOrder: meta.sortOrder,
      bodyEn: json['body_en']?.toString(),
      bodyAr: json['body_ar']?.toString(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  String body(String lang) {
    if (lang == 'ar') return bodyAr ?? bodyEn ?? '';
    return bodyEn ?? bodyAr ?? '';
  }
}

class LegalProvider extends ChangeNotifier {
  LegalProvider(this._api);
  final ApiClient _api;

  List<LegalPageMeta> _pages = [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<LegalPageMeta> get pages => List.unmodifiable(_pages);
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  Future<void> loadPages({bool force = false}) async {
    if (_loading) return;
    if (_loaded && !force) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.get('/legal/pages');
      final list = (res.data as List?) ?? [];
      _pages = list
          .map((e) => LegalPageMeta.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      _loaded = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<LegalPage?> fetchPage(String slug) async {
    try {
      final res = await _api.get('/legal/pages/$slug');
      return LegalPage.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (_) {
      return null;
    }
  }
}
