import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../library/chapter_reader_screen.dart';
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
    final c = DbColors.of(context);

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
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(title, overflow: TextOverflow.ellipsis)),
      body: _units.isEmpty
          ? DbEmptyState(
              icon: LucideIcons.bookOpen,
              title: t.t('marketplace.noContent'),
            )
          : ListView(
              padding: const EdgeInsets.all(DbSpace.x4),
              children: _units.map((u) => _unitCard(u, t, lang, c)).toList(),
            ),
    );
  }

  Widget _unitCard(Map<String, dynamic> u, dynamic t, String lang, DbColors c) {
    final lessons = ((u['lessons'] as List?) ?? []).cast<Map>();
    final title = _str(u, ['title_$lang', 'title', 'name', 'title_ar']);
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x4),
      child: DbCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(DbSpace.x4),
              child: Text(title, style: DbType.titleLg.copyWith(color: c.text, fontSize: 17)),
            ),
            Divider(height: 1, color: c.border),
            for (var i = 0; i < lessons.length; i++) ...[
              Builder(builder: (context) {
                final m = Map<String, dynamic>.from(lessons[i]);
                final lt = _str(m, ['title_$lang', 'title', 'name', 'title_ar']);
                final id = _str(m, ['id']);
                return DbListRow(
                  title: lt,
                  trailing: Icon(LucideIcons.play, color: c.primary),
                  onTap: () {
                    final raw = lessons[i]['has_custom_layout'];
                    final hasLayout = raw == true || raw == 1 || raw == '1';
                    final useWebView = hasLayout && !kIsWeb;
                    if (useWebView) {
                      Navigator.pushNamed(context, '/school/lessons/webview', arguments: {'lessonId': id});
                      return;
                    }
                    // text, PDF, EPUB and TXT chapters read in the library reader (it hands interactive
                    // chapters over to the lesson player itself)
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ChapterReaderScreen(bookId: widget.bookId, lessonId: id)),
                    );
                  },
                );
              }),
              if (i < lessons.length - 1) Divider(height: 1, color: c.border, indent: DbSpace.x4, endIndent: DbSpace.x4),
            ],
          ],
        ),
      ),
    );
  }
}
