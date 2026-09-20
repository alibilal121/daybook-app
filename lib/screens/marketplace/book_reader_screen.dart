import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';
import 'marketplace_api.dart';

class BookReaderScreen extends StatefulWidget {
  const BookReaderScreen({super.key, required this.bookId});
  final String bookId;

  @override
  State<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<BookReaderScreen> {
  late final MarketplaceApi _api;
  Map<String, dynamic>? _book;
  List<Map<String, dynamic>> _units = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    Map<String, dynamic>? book;
    List<Map<String, dynamic>> units = [];

    // Try 1: full book with tree
    try {
      book = await _api.getBook(widget.bookId);
      final raw = book['units'] ?? book['tree'] ?? book['curriculum'];
      if (raw is List) {
        units = raw.cast<Map<String, dynamic>>();
      }
    } catch (_) {}

    // Try 2: dedicated tree endpoint
    if (units.isEmpty) {
      for (final path in [
        '/marketplace/books/${widget.bookId}/tree',
        '/marketplace/books/${widget.bookId}/units',
        '/school/books/${widget.bookId}/tree',
      ]) {
        try {
          final r = await api.get(path);
          final d = r.data;
          final raw = d is Map ? (d['units'] ?? d['tree'] ?? d['data']) : d;
          if (raw is List && raw.isNotEmpty) {
            units = raw.cast<Map<String, dynamic>>();
            break;
          }
        } catch (_) {}
      }
    }

    if (!mounted) return;
    setState(() {
      _book = book;
      _units = units;
      _loading = false;
    });
  }

  String _str(Map<String, dynamic> m, List<String> keys, [String fb = '']) {
    for (final k in keys) {
      final v = m[k];
      if (v != null && v.toString().isNotEmpty) return v.toString();
    }
    return fb;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final p = AppPalette.of(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('common.loading'))),
        body: const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6)),
      );
    }

    final title = _book == null
        ? t.t('marketplace.book')
        : MarketplaceApi.localized(_book!, 'title', lang);

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(title: Text(title, overflow: TextOverflow.ellipsis)),
      body: _units.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('📖', style: TextStyle(fontSize: 52)),
                  const SizedBox(height: 12),
                  Text(t.t('marketplace.noContent'),
                      style: TextStyle(color: p.slate)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: _units.map((u) => _unitCard(u, t, lang, p)).toList(),
            ),
    );
  }

  Widget _unitCard(Map<String, dynamic> u, dynamic t, String lang, AppPalette p) {
    final lessons = ((u['lessons'] as List?) ?? []).cast<Map>();
    final title = _str(u, ['title_$lang', 'title', 'name', 'title_ar']);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ),
          Divider(height: 1, color: p.line),
          ...lessons.map((l) {
            final m = Map<String, dynamic>.from(l);
            final lt = _str(m, ['title_$lang', 'title', 'name', 'title_ar']);
            final id = _str(m, ['id']);
            return ListTile(
              title: Text(lt),
              trailing: const Icon(Icons.play_arrow),
              onTap: () {
                final raw = l['has_custom_layout'];
                final hasLayout = raw == true || raw == 1 || raw == '1';
                final useWebView = hasLayout && !kIsWeb;
                Navigator.pushNamed(
                  context,
                  useWebView
                      ? '/school/lessons/webview'
                      : '/school/lessons',
                  arguments: {'lessonId': id},
                );
              },
            );
          }).toList(),
        ],
      ),
    );
  }
}
