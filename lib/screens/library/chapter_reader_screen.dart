import '../../widgets/db/db.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../marketplace/marketplace_api.dart';
import 'audio_pane.dart';
import 'file_viewer.dart';
import 'library_text.dart';
import 'progress_saver.dart';
import 'study_shell.dart';

/// Reads one chapter of a marketplace book: text chapters as an article, PDF/EPUB/TXT chapters in the file viewer.
/// Chapters with interactive blocks open in the existing lesson player instead.
class ChapterReaderScreen extends StatefulWidget {
  const ChapterReaderScreen({super.key, required this.bookId, required this.lessonId});
  final String bookId;
  final String lessonId;
  @override
  State<ChapterReaderScreen> createState() => _ChapterReaderScreenState();
}

class _ChapterReaderScreenState extends State<ChapterReaderScreen> {
  Map<String, dynamic>? _data;
  bool _failed = false;
  ProgressSaver? _saver;
  int _pct = 0;
  final _scroll = ScrollController();

  static const _textTypes = {'heading', 'paragraph', 'bulletList', 'code', 'file', 'audio'};

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> get _blocks {
    final c = _data?['content'];
    final raw = c is Map ? c['blocks'] : null;
    return raw is List ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];
  }

  Map<String, dynamic>? get _fileBlock {
    for (final b in _blocks) {
      if (b['type'] == 'file') return b;
    }
    return null;
  }

  Map<String, dynamic>? get _audioBlock {
    for (final b in _blocks) {
      final tr = (b['props'] as Map?)?['tracks'];
      if (b['type'] == 'audio' && tr is List && tr.isNotEmpty) return b;
    }
    return null;
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    try {
      final r = await api.get('/marketplace/books/${widget.bookId}/lessons/${widget.lessonId}');
      final d = Map<String, dynamic>.from(r.data as Map);
      if (!mounted) return;
      _data = d;
      final isFile = _fileBlock != null || _audioBlock != null;
      final readable = _blocks.isNotEmpty && _blocks.every((b) => _textTypes.contains(b['type']));
      if (!isFile && !readable) {
        // interactive chapter: hand over to the lesson player
        Navigator.pushReplacementNamed(context, '/school/lessons', arguments: {'lessonId': widget.lessonId});
        return;
      }
      if (d['owned'] == true) {
        api.post('/marketplace/books/${widget.bookId}/progress', data: {'lesson_id': widget.lessonId, 'progress_pct': 0}).then((_) {}, onError: (_) {}); // remembers this as the last chapter
      }
      _saver = ProgressSaver((pos, pct) => api.post('/marketplace/books/${widget.bookId}/progress', data: {'lesson_id': widget.lessonId, 'progress_pct': pct, 'position': pos}));
      final saved = d['saved'];
      _pct = saved is Map ? ((saved['progress_pct'] as num?)?.toInt() ?? 0) : 0;
      setState(() {});
      if (_fileBlock == null && _audioBlock == null) _restoreArticle(positionOf(saved is Map ? saved['position'] : null));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _restoreArticle(Map<String, dynamic>? pos) {
    final r = (pos?['scroll'] as num?)?.toDouble() ?? 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (r > 0 && _scroll.hasClients) _scroll.jumpTo(r.clamp(0.0, 1.0) * _scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _saver?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _open(Map? target) {
    if (target == null || target['locked'] == true) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ChapterReaderScreen(bookId: widget.bookId, lessonId: '${target['id']}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final t = LibText(lang);
    final d = _data;
    if (_failed) return Scaffold(appBar: AppBar(), body: Center(child: Text(t.loadFailed)));
    if (d == null || _saver == null) return Scaffold(appBar: AppBar(), body: const DbLessonShimmer(showHeader: false));
    final lesson = Map<String, dynamic>.from(d['lesson'] as Map);
    final title = MarketplaceApi.localized(lesson, 'title', lang);
    final file = _fileBlock;
    final audio = _audioBlock;
    final prev = d['prev'] is Map ? d['prev'] as Map : null;
    final next = d['next'] is Map ? d['next'] as Map : null;

    final Widget body = audio != null
        ? AudioPane(
            tracks: ((audio['props'] as Map)['tracks'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(),
            lang: lang,
            saved: positionOf((d['saved'] as Map?)?['position']),
            onPosition: (pos, pct) {
              _saver!.update(pos, pct);
              if (pct != _pct) setState(() => _pct = pct);
            },
          )
        : file != null
        ? FileViewer(
            apiPath: '/marketplace/books/${widget.bookId}/lessons/${widget.lessonId}/file',
            kind: '${(file['props'] as Map?)?['kind'] ?? 'pdf'}',
            lang: lang,
            saved: positionOf((d['saved'] as Map?)?['position']),
            onPosition: (pos, pct) {
              _saver!.update(pos, pct);
              if (pct != _pct) setState(() => _pct = pct);
            },
          )
        : NotificationListener<ScrollNotification>(
            onNotification: (n) {
              final max = n.metrics.maxScrollExtent;
              if (max > 0) {
                final r = (n.metrics.pixels / max).clamp(0.0, 1.0);
                _saver!.update({'scroll': double.parse(r.toStringAsFixed(4))}, (r * 100).round());
                final p = (r * 100).round();
                if (p != _pct) setState(() => _pct = p);
              }
              return false;
            },
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
              children: [for (final b in _blocks) _block(b), const SizedBox(height: 24)],
            ),
          );

    return StudyShell(
      title: title,
      lang: lang,
      pct: _pct,
      bottom: SafeArea(
        top: false,
        child: Row(children: [
          TextButton.icon(onPressed: prev != null ? () => _open(prev) : null, icon: const Icon(LucideIcons.chevronLeft), label: Text(t.previous)),
          const Spacer(),
          TextButton.icon(onPressed: next != null && next['locked'] != true ? () => _open(next) : null, icon: const Icon(LucideIcons.chevronRight), label: Text(t.next)),
        ]),
      ),
      child: body,
    );
  }

  String _text(Map<String, dynamic> b) {
    final c = b['content'];
    return c is List ? c.map((e) => e is Map ? '${e['text'] ?? ''}' : '').join('') : '';
  }

  Widget _block(Map<String, dynamic> b) {
    switch (b['type']) {
      case 'heading':
        final lvl = ((b['props'] as Map?)?['level'] as num?)?.toInt() ?? 2;
        return Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_text(b), style: TextStyle(fontSize: lvl <= 1 ? 26 : lvl == 2 ? 21 : 18, fontWeight: FontWeight.w800, height: 1.3)),
            const SizedBox(height: 6),
            // a line under the heading; a short accent bar marks where the section starts
            Stack(children: [
              Divider(height: 2, thickness: lvl <= 2 ? 2 : 1, color: Theme.of(context).dividerColor),
              Container(width: 48, height: 2, color: Theme.of(context).colorScheme.primary),
            ]),
          ]),
        );
      case 'bulletList':
        final items = (b['items'] as List?) ?? const [];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final i in items) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('•  $i', style: const TextStyle(fontSize: 17, height: 1.6))),
          ]),
        );
      case 'code':
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(8)),
          child: SelectableText(_text(b), textDirection: TextDirection.ltr, style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5, height: 1.5)),
        );
      default:
        return Padding(padding: const EdgeInsets.only(bottom: 12), child: SelectableText(_text(b), style: const TextStyle(fontSize: 17, height: 1.7)));
    }
  }
}
