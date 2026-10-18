import '../../widgets/db/db.dart';
import '../../core/i18n/l10n.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import 'library_text.dart';

typedef PositionCallback = void Function(
    Map<String, dynamic> position, int pct);

/// Opens a book file (PDF, EPUB or TXT) fetched from an authenticated API path and reports the reading
/// position, in the same shape the web reader saves ({scroll, page, zoom}), so a book resumes on any device.
class FileViewer extends StatefulWidget {
  const FileViewer(
      {super.key,
      required this.apiPath,
      required this.kind,
      required this.lang,
      required this.onPosition,
      this.saved});

  final String apiPath;
  final String kind; // pdf | epub | txt
  final String lang;
  final Map<String, dynamic>? saved;
  final PositionCallback onPosition;

  @override
  State<FileViewer> createState() => _FileViewerState();
}

class _FileViewerState extends State<FileViewer> {
  Uint8List? _bytes;
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final api = context.read<ApiClient>();
      final r = await api.dio.get<List<int>>(
        widget.apiPath,
        options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: const Duration(minutes: 3)),
      );
      if (!mounted) return;
      setState(() => _bytes = Uint8List.fromList(r.data ?? const []));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _download() async {
    final bytes = _bytes;
    if (bytes == null || _saving) return;
    setState(() => _saving = true);
    try {
      final extension = const {'pdf', 'epub', 'txt'}.contains(widget.kind)
          ? widget.kind
          : 'txt';
      final mime = switch (extension) {
        'pdf' => 'application/pdf',
        'epub' => 'application/epub+zip',
        _ => 'text/plain',
      };
      final safeId = widget.apiPath
          .split('/')
          .where((part) => part.isNotEmpty)
          .toList(growable: false);
      final fileId = safeId.length >= 2 ? safeId[safeId.length - 2] : 'chapter';
      final filename =
          'erydu-${fileId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '')}.$extension';
      final saved = await FilePicker.saveFile(
        fileName: filename,
        bytes: bytes,
        mimeType: mime,
      );
      if (!mounted) return;
      if (saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.lang == 'ar'
              ? 'تم حفظ الملف على جهازك.'
              : context.t('ui.file_saved_to_your_device')),
        ));
      }
    } catch (e) {
      debugPrint('[book file] save failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.lang == 'ar'
              ? 'تعذّر تنزيل الملف. أعد المحاولة.'
              : context.t('ui.download_failed_please_try_again')),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = LibText(widget.lang);
    if (_failed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(t.loadFailed),
        ),
      );
    }
    final b = _bytes;
    if (b == null) return const DbLessonShimmer(showHeader: false);
    final Widget reader;
    switch (widget.kind) {
      case 'pdf':
        reader = kIsWeb
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(t.pdfWeb),
                ),
              )
            : _PdfPane(
                bytes: b,
                saved: widget.saved,
                onPosition: widget.onPosition,
                lang: widget.lang,
              );
      case 'epub':
        reader = _EpubPane(
          bytes: b,
          saved: widget.saved,
          onPosition: widget.onPosition,
          lang: widget.lang,
        );
      default:
        reader = _TextPane(
          bytes: b,
          saved: widget.saved,
          onPosition: widget.onPosition,
        );
    }
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: _saving ? null : _download,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.download, size: 18),
            label: Text(widget.lang == 'ar' ? 'تنزيل الملف' : context.t('ui.download_file')),
          ),
        ),
        Expanded(child: reader),
      ],
    );
  }
}

int _intOf(Object? v, int fb) =>
    v is num ? v.toInt() : int.tryParse('$v') ?? fb;
double _dblOf(Object? v, double fb) =>
    v is num ? v.toDouble() : double.tryParse('$v') ?? fb;

// ---------------------------------------------------------------- PDF
class _PdfPane extends StatefulWidget {
  const _PdfPane(
      {required this.bytes,
      required this.saved,
      required this.onPosition,
      required this.lang});
  final Uint8List bytes;
  final Map<String, dynamic>? saved;
  final PositionCallback onPosition;
  final String lang;
  @override
  State<_PdfPane> createState() => _PdfPaneState();
}

class _PdfPaneState extends State<_PdfPane> {
  late final PdfControllerPinch _c;
  int _pages = 0;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _page = _intOf(widget.saved?['page'], 1).clamp(1, 100000);
    _c = PdfControllerPinch(
        document: PdfDocument.openData(widget.bytes), initialPage: _page);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = LibText(widget.lang);
    return Column(children: [
      Expanded(
        child: PdfViewPinch(
          controller: _c,
          onDocumentLoaded: (d) => setState(() => _pages = d.pagesCount),
          onPageChanged: (p) {
            _page = p;
            setState(() {});
            if (_pages > 0) {
              widget.onPosition(
                  {'page': p, 'zoom': 1}, ((p / _pages) * 100).round());
            }
          },
        ),
      ),
      if (_pages > 0)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text('${t.page} $_page / $_pages',
              style: const TextStyle(fontSize: 12)),
        ),
    ]);
  }
}

// ---------------------------------------------------------------- TXT
class _TextPane extends StatefulWidget {
  const _TextPane(
      {required this.bytes, required this.saved, required this.onPosition});
  final Uint8List bytes;
  final Map<String, dynamic>? saved;
  final PositionCallback onPosition;
  @override
  State<_TextPane> createState() => _TextPaneState();
}

class _TextPaneState extends State<_TextPane> {
  final _sc = ScrollController();
  late final String _text = utf8.decode(widget.bytes, allowMalformed: true);

  @override
  void initState() {
    super.initState();
    final r = _dblOf(widget.saved?['scroll'], 0).clamp(0.0, 1.0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_sc.hasClients || r <= 0) return;
      _sc.jumpTo(r * _sc.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        final max = n.metrics.maxScrollExtent;
        if (max > 0) {
          final r = (n.metrics.pixels / max).clamp(0.0, 1.0);
          widget.onPosition({'scroll': double.parse(r.toStringAsFixed(4))},
              (r * 100).round());
        }
        return false;
      },
      child: SingleChildScrollView(
        controller: _sc,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
        child: SelectableText(_text,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 17, height: 1.6)),
      ),
    );
  }
}

// ---------------------------------------------------------------- EPUB
class _EpubBook {
  _EpubBook(this.spine, this.toc, this.files);
  final List<String> spine; // file paths in reading order
  final List<MapEntry<String, int>> toc; // label -> spine index
  final Map<String, List<int>> files;
}

String _dir(String p) =>
    p.contains('/') ? p.substring(0, p.lastIndexOf('/') + 1) : '';
String _resolve(String base, String href) {
  final out = <String>[];
  for (final part
      in (base + Uri.decodeFull(href.split('#').first)).split('/')) {
    if (part == '..') {
      if (out.isNotEmpty) out.removeLast();
    } else if (part.isNotEmpty && part != '.') {
      out.add(part);
    }
  }
  return out.join('/');
}

String? _attr(String tag, String name) =>
    RegExp('$name\\s*=\\s*[\\x22\\x27]([^\\x22\\x27]*)[\\x22\\x27]',
            caseSensitive: false)
        .firstMatch(tag)
        ?.group(1);

_EpubBook _openEpub(Uint8List bytes) {
  final arc = ZipDecoder().decodeBytes(bytes);
  final files = <String, List<int>>{
    for (final f in arc.files)
      if (f.isFile) f.name: f.content as List<int>
  };
  String read(String p) =>
      utf8.decode(files[p] ?? const [], allowMalformed: true);
  final container = read('META-INF/container.xml');
  final opfPath = _attr(
      RegExp(r'<rootfile\b[^>]*>', caseSensitive: false)
              .firstMatch(container)
              ?.group(0) ??
          '',
      'full-path');
  if (opfPath == null || !files.containsKey(opfPath)) {
    throw const FormatException('no opf');
  }
  final base = _dir(opfPath);
  final opf = read(opfPath);
  final manifest = <String, Map<String, String>>{};
  for (final m
      in RegExp(r'<item\b[^>]*>', caseSensitive: false).allMatches(opf)) {
    final tag = m.group(0)!;
    final id = _attr(tag, 'id');
    final href = _attr(tag, 'href');
    if (id != null && href != null) {
      manifest[id] = {
        'href': href,
        'type': _attr(tag, 'media-type') ?? '',
        'props': _attr(tag, 'properties') ?? ''
      };
    }
  }
  final spine = <String>[];
  for (final m
      in RegExp(r'<itemref\b[^>]*>', caseSensitive: false).allMatches(opf)) {
    final it = manifest[_attr(m.group(0)!, 'idref')];
    if (it != null && it['type']!.contains('html')) {
      spine.add(_resolve(base, it['href']!));
    }
  }
  if (spine.isEmpty) throw const FormatException('empty spine');

  final toc = <MapEntry<String, int>>[];
  void add(String label, String href, String from) {
    final idx = spine.indexOf(_resolve(from, href));
    final l = label
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (l.isNotEmpty && idx >= 0) toc.add(MapEntry(l, idx));
  }

  final navItem = manifest.values
      .where((m) => m['props']!.split(' ').contains('nav'))
      .toList();
  if (navItem.isNotEmpty &&
      files.containsKey(_resolve(base, navItem.first['href']!))) {
    final navPath = _resolve(base, navItem.first['href']!);
    for (final m
        in RegExp(r'<a\b([^>]*)>(.*?)</a>', caseSensitive: false, dotAll: true)
            .allMatches(read(navPath))) {
      final href = _attr(m.group(1)!, 'href');
      if (href != null) add(m.group(2)!, href, _dir(navPath));
    }
  } else {
    final ncx = manifest.values
        .where((m) => m['type'] == 'application/x-dtbncx+xml')
        .toList();
    if (ncx.isNotEmpty) {
      final ncxPath = _resolve(base, ncx.first['href']!);
      for (final m in RegExp(
              r'<navPoint\b.*?<text>(.*?)</text>.*?<content\b([^>]*)/?>',
              caseSensitive: false,
              dotAll: true)
          .allMatches(read(ncxPath))) {
        final src = _attr(m.group(2)!, 'src');
        if (src != null) add(m.group(1)!, src, _dir(ncxPath));
      }
    }
  }
  return _EpubBook(
      spine,
      toc.isEmpty
          ? [for (var i = 0; i < spine.length; i++) MapEntry('${i + 1}', i)]
          : toc,
      files);
}

/// A chapter as a self-contained, script-free page in the reader's typography; images are inlined.
String _chapterPage(_EpubBook b, int idx, {required bool rtl}) {
  final path = b.spine[idx];
  var html = utf8.decode(b.files[path] ?? const [], allowMalformed: true);
  final body =
      RegExp(r'<body\b[^>]*>(.*)</body>', caseSensitive: false, dotAll: true)
              .firstMatch(html)
              ?.group(1) ??
          html;
  html = body
      .replaceAll(
          RegExp(r'<(script|style|iframe|object|embed|form|link)\b.*?</\1>',
              caseSensitive: false, dotAll: true),
          '')
      .replaceAll(
          RegExp(r'<(script|style|iframe|object|embed|form|link)\b[^>]*/?>',
              caseSensitive: false),
          '')
      .replaceAll(
          RegExp(r'\son\w+\s*=\s*("[^"]*"|\x27[^\x27]*\x27)',
              caseSensitive: false),
          '')
      .replaceAll(
          RegExp(r'\sstyle\s*=\s*("[^"]*"|\x27[^\x27]*\x27)',
              caseSensitive: false),
          '');
  html = html.replaceAllMapped(
      RegExp(
          r'<img\b([^>]*?)\bsrc\s*=\s*[\x22\x27]([^\x22\x27]+)[\x22\x27]([^>]*)>',
          caseSensitive: false), (m) {
    final src = m.group(2)!;
    if (src.startsWith('data:')) return m.group(0)!;
    final f = b.files[_resolve(_dir(path), src)];
    if (f == null) return '';
    final ext = src.split('.').last.toLowerCase();
    final mime = {
          'png': 'image/png',
          'gif': 'image/gif',
          'webp': 'image/webp',
          'svg': 'image/svg+xml'
        }[ext] ??
        'image/jpeg';
    return '<img${m.group(1)} src="data:$mime;base64,${base64Encode(f)}"${m.group(3)}>';
  });
  return '<!doctype html><html dir="${rtl ? 'rtl' : 'auto'}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
      '<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; img-src data:; style-src \'unsafe-inline\'">'
      '<style>body{font:18px/1.7 Georgia,serif;margin:0;padding:18px 20px 56px;background:transparent;color:#1c1917}'
      'img{max-width:100%;height:auto}pre{white-space:pre-wrap;background:#0001;padding:10px;border-radius:8px}a{color:inherit}</style></head><body>$html</body></html>';
}

class _EpubPane extends StatefulWidget {
  const _EpubPane(
      {required this.bytes,
      required this.saved,
      required this.onPosition,
      required this.lang});
  final Uint8List bytes;
  final Map<String, dynamic>? saved;
  final PositionCallback onPosition;
  final String lang;
  @override
  State<_EpubPane> createState() => _EpubPaneState();
}

class _EpubPaneState extends State<_EpubPane> {
  _EpubBook? _book;
  bool _bad = false;
  int _idx = 0;
  double _pendingScroll = 0;
  WebViewController? _web;

  @override
  void initState() {
    super.initState();
    _idx = (_intOf(widget.saved?['page'], 1) - 1).clamp(0, 100000);
    _pendingScroll = _dblOf(widget.saved?['scroll'], 0).clamp(0.0, 1.0);
    try {
      final b = _openEpub(widget.bytes);
      _book = b;
      _idx = _idx.clamp(0, b.spine.length - 1);
    } catch (_) {
      _bad = true;
    }
  }

  void _go(int i) {
    final b = _book!;
    setState(() {
      _idx = i.clamp(0, b.spine.length - 1);
      _pendingScroll = 0;
    });
    _web = null;
    widget.onPosition({'page': _idx + 1, 'scroll': 0},
        ((_idx / b.spine.length) * 100).round());
  }

  Future<void> _report() async {
    final b = _book;
    final w = _web;
    if (b == null || w == null) return;
    final r = await w.runJavaScriptReturningResult(
        'Math.min(1, window.scrollY / Math.max(1, document.documentElement.scrollHeight - window.innerHeight))');
    final ratio = _dblOf(r, 0).clamp(0.0, 1.0);
    widget.onPosition(
        {'page': _idx + 1, 'scroll': double.parse(ratio.toStringAsFixed(4))},
        (((_idx + ratio) / b.spine.length) * 100).round());
  }

  void _contents() {
    final b = _book!;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => ListView(children: [
        for (final e in b.toc)
          ListTile(
              title: Text(e.key, maxLines: 2, overflow: TextOverflow.ellipsis),
              selected: e.value == _idx,
              onTap: () {
                Navigator.pop(context);
                _go(e.value);
              }),
      ]),
    );
  }

  WebViewController _chapterController(_EpubBook book, bool rtl) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..enableZoom(false);
    controller.setNavigationDelegate(NavigationDelegate(
      onNavigationRequest: (request) {
        final uri = Uri.tryParse(request.url);
        if (uri == null ||
            const {'about', 'data', 'blob'}.contains(uri.scheme)) {
          return NavigationDecision.navigate;
        }
        return NavigationDecision.prevent;
      },
      onPageFinished: (_) async {
        if (_pendingScroll > 0) {
          await controller.runJavaScript(
            'window.scrollTo(0, ${_pendingScroll.toStringAsFixed(4)} * Math.max(0, document.documentElement.scrollHeight - window.innerHeight))',
          );
          _pendingScroll = 0;
        }
        _report();
      },
    ));
    controller.loadHtmlString(_chapterPage(book, _idx, rtl: rtl));
    return controller;
  }

  @override
  Widget build(BuildContext context) {
    final t = LibText(widget.lang);
    final b = _book;
    if (_bad || b == null) return Center(child: Text(t.epubBroken));
    final rtl = widget.lang == 'ar' || widget.lang == 'ku';
    return Column(children: [
      Expanded(
        child: WebViewWidget(
          key: ValueKey(_idx),
          controller: _web ??= _chapterController(b, rtl),
        ),
      ),
      Row(children: [
        TextButton.icon(
            onPressed: _idx > 0 ? () => _go(_idx - 1) : null,
            icon: const Icon(LucideIcons.chevronLeft),
            label: Text(t.previous)),
        const Spacer(),
        TextButton(
            onPressed: _contents,
            child: Text('${_idx + 1} / ${b.spine.length}')),
        const Spacer(),
        TextButton.icon(
            onPressed: _idx < b.spine.length - 1 ? () => _go(_idx + 1) : null,
            icon: const Icon(LucideIcons.chevronRight),
            label: Text(t.next)),
      ]),
    ]);
  }
}
