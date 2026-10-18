import '../../widgets/db/db.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'file_viewer.dart';
import 'library_text.dart';
import 'progress_saver.dart';
import 'study_shell.dart';

/// Reads a book the learner uploaded (private to their account).
class MyBookReaderScreen extends StatefulWidget {
  const MyBookReaderScreen({super.key, required this.bookId});
  final String bookId;
  @override
  State<MyBookReaderScreen> createState() => _MyBookReaderScreenState();
}

class _MyBookReaderScreenState extends State<MyBookReaderScreen> {
  Map<String, dynamic>? _book;
  bool _failed = false;
  ProgressSaver? _saver;
  int _pct = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    try {
      final r = await api.get('/library/mine/${widget.bookId}');
      final b = Map<String, dynamic>.from(r.data as Map);
      if (!mounted) return;
      _saver = ProgressSaver((pos, pct) => api.post('/library/mine/${widget.bookId}/progress', data: {'progress_pct': pct, 'position': pos}));
      setState(() {
        _book = b;
        _pct = (b['progress_pct'] as num?)?.toInt() ?? 0;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _saver?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final t = LibText(lang);
    final b = _book;
    if (_failed) return Scaffold(appBar: AppBar(), body: Center(child: Text(t.loadFailed)));
    if (b == null) return Scaffold(appBar: AppBar(), body: const DbLessonShimmer(showHeader: false));
    return StudyShell(
      title: t.myBooks,
      subtitle: '${b['title'] ?? ''}',
      lang: lang,
      pct: _pct,
      child: FileViewer(
        apiPath: '/library/mine/${widget.bookId}/file',
        kind: '${b['kind']}',
        lang: lang,
        saved: positionOf(b['position']),
        onPosition: (pos, pct) {
          _saver?.update(pos, pct);
          if (pct != _pct) setState(() => _pct = pct);
        },
      ),
    );
  }
}
