import '../../core/i18n/l10n.dart';
import 'dart:io' show File;

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'marketplace_api.dart';
import '../../features/school/providers/school_provider.dart';
import '../library/library_text.dart';
import 'widgets/book_card.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late final MarketplaceApi _api;
  List<Map<String, dynamic>> _books = [];
  bool _loading = true;
  bool _error = false;
  List<Map<String, dynamic>> _mine = [];
  bool _uploading = false;
  Set<String> _schoolBooks = {};
  String? _schoolGrade;
  bool _schoolImportsLoading = true, _schoolImportsError = false;
  String? _schoolImportBusy;

  Future<void> _loadSchoolImports() async {
    try {
      final r =
          await context.read<ApiClient>().get('/school/me/library-imports');
      if (!mounted) return;
      setState(() {
        _schoolGrade = r.data['grade_id']?.toString();
        _schoolBooks = ((r.data['book_ids'] as List?) ?? [])
            .map((e) => e.toString())
            .toSet();
        _schoolImportsError = false;
        _schoolImportsLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _schoolImportsError = true;
          _schoolImportsLoading = false;
        });
      }
    }
  }

  Future<void> _toggleSchoolBook(Map<String, dynamic> b) async {
    if (_schoolImportBusy != null) return;
    if (_schoolImportsError) {
      await _loadSchoolImports();
      return;
    }
    if (_schoolGrade == null) {
      await Navigator.pushNamed(context, '/school');
      if (mounted) await _loadSchoolImports();
      return;
    }
    final id = b['id'].toString();
    setState(() => _schoolImportBusy = id);
    try {
      final r = await context.read<ApiClient>().put(
          '/school/me/library-imports/$id',
          data: {'imported': !_schoolBooks.contains(id)});
      if (!mounted) return;
      setState(() {
        _schoolBooks = ((r.data['book_ids'] as List?) ?? [])
            .map((e) => e.toString())
            .toSet();
      });
      await context
          .read<SchoolProvider>()
          .load(lang: context.read<LocaleProvider>().locale.languageCode);
    } catch (_) {
      if (mounted) {
        _snack(Localizations.localeOf(context).languageCode == 'ar'
            ? 'تعذّر تغيير كتب الصف. أعد المحاولة.'
            : context.t('ui.could_not_update_class_books_try_again'));
      }
    } finally {
      if (mounted) setState(() => _schoolImportBusy = null);
    }
  }

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
    _loadMine();
    _loadSchoolImports();
  }

  Future<void> _loadMine() async {
    try {
      final r = await context.read<ApiClient>().get('/library/mine');
      final raw = r.data is List ? r.data as List : const [];
      if (mounted) {
        setState(() => _mine = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList());
      }
    } catch (_) {/* the shelf just stays empty */}
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _addBook(LibText t) async {
    final file = await FilePicker.pickFile();
    final path = file?.path;
    if (path == null) return;
    final name = path.split('/').last;
    if (!RegExp(r'\.(pdf|epub|txt)$', caseSensitive: false).hasMatch(name)) {
      return _snack(t.upBadFile);
    }
    final size = await File(path).length();
    if (size > 60 * 1024 * 1024) return _snack(t.upTooBig);
    if (!mounted) return;
    final ctl =
        TextEditingController(text: name.replaceAll(RegExp(r'\.[^.]+$'), ''));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.addBook),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                  controller: ctl,
                  maxLength: 200,
                  decoration: InputDecoration(labelText: t.bookTitle)),
              Text(t.rightsNote, style: const TextStyle(fontSize: 12)),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(t.upload)),
        ],
      ),
    );
    if (ok != true || !mounted) {
      ctl.dispose();
      return;
    }
    final dio = context.read<ApiClient>().dio;
    final title = ctl.text.trim();
    ctl.dispose();
    setState(() => _uploading = true);
    try {
      final form = FormData.fromMap({
        'title': title,
        'file': await MultipartFile.fromFile(path, filename: name)
      });
      final r = await dio.post('/library/mine',
          data: form,
          options: Options(
              sendTimeout: const Duration(minutes: 3),
              receiveTimeout: const Duration(minutes: 3)));
      if (mounted && r.data is Map) {
        setState(
            () => _mine = [Map<String, dynamic>.from(r.data as Map), ..._mine]);
      }
    } on DioException catch (e) {
      final code = e.response?.data is Map ? e.response!.data['code'] : null;
      _snack(code == 'BAD_FILE'
          ? t.upBadFile
          : code == 'FILE_TOO_LARGE'
              ? t.upTooBig
              : (code == 'TOO_MANY_BOOKS' || code == 'QUOTA')
                  ? t.upFull
                  : t.upFailed);
    } catch (_) {
      _snack(t.upFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  List<Map<String, dynamic>> _removed = [];
  bool _showRemoved = false;
  String _fLang = '';
  String _fType = ''; // audio | text
  String _fStage = '';

  List<Map<String, dynamic>> get _shown => _books.where((b) {
        bool flag(Object? v) => v == true || v == 1 || v == '1';
        if (_fLang.isNotEmpty && b['language'] != _fLang) return false;
        if (_fStage.isNotEmpty && b['stage'] != _fStage) return false;
        if (_fType == 'audio' && !flag(b['has_audio'])) return false;
        if (_fType == 'text' && !flag(b['has_text'])) return false;
        return true;
      }).toList();

  Widget _filters(LibText t) {
    final langs = _books
        .map((b) => b['language'])
        .whereType<String>()
        .toSet()
        .toList()
      ..sort();
    Widget dd(String label, String value, Map<String, String> items,
            ValueChanged<String> on) =>
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: DropdownButton<String>(
            value: value,
            hint: Text(label),
            items: [
              DropdownMenuItem(value: '', child: Text('$label: ${t.fAll}')),
              for (final e in items.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value))
            ],
            onChanged: (v) => setState(() => on(v ?? '')),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(DbSpace.x4, DbSpace.x3, DbSpace.x4, 0),
      child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            dd(t.fLanguage, _fLang, {for (final c in langs) c: t.langName(c)},
                (v) => _fLang = v),
            dd(t.fType, _fType, {'audio': t.fAudio, 'text': t.fText},
                (v) => _fType = v),
            dd(
                t.fStage,
                _fStage,
                {
                  'kg': t.stKg,
                  'primary': t.stPrimary,
                  'middle': t.stMiddle,
                  'secondary': t.stSecondary,
                  'adult': t.stAdult
                },
                (v) => _fStage = v),
          ])),
    );
  }

  Future<void> _hideBook(Map<String, dynamic> b, LibText t) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(t.confirmHide),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(t.remove)),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await context
          .read<ApiClient>()
          .post('/marketplace/my-purchases/${b['id']}/hide');
      if (mounted) {
        setState(() {
          _books.removeWhere((x) => x['id'] == b['id']);
          _removed = [b, ..._removed];
        });
      }
    } catch (_) {/* stays on the shelf */}
  }

  Future<void> _restoreBook(Map<String, dynamic> b) async {
    try {
      await context
          .read<ApiClient>()
          .post('/marketplace/my-purchases/${b['id']}/unhide');
      if (mounted) {
        setState(() {
          _removed.removeWhere((x) => x['id'] == b['id']);
          _books = [b, ..._books];
        });
      }
    } catch (_) {/* stays removed */}
  }

  Future<void> _toggleRemoved() async {
    setState(() => _showRemoved = !_showRemoved);
    if (!_showRemoved) return;
    try {
      final r = await context
          .read<ApiClient>()
          .get('/marketplace/my-purchases', queryParams: {'hidden': 1});
      final raw = r.data is List ? r.data as List : const [];
      if (mounted) {
        setState(() => _removed = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList());
      }
    } catch (_) {
      if (mounted) setState(() => _removed = []);
    }
  }

  Future<void> _removeBook(Map<String, dynamic> b, LibText t) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(t.confirmRemove),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(t.remove)),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await context.read<ApiClient>().delete('/library/mine/${b['id']}');
      if (mounted) setState(() => _mine.removeWhere((x) => x['id'] == b['id']));
    } catch (_) {/* stays in the list */}
  }

  Widget _mineShelf(LibText t, DbColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(DbSpace.x4, DbSpace.x4, DbSpace.x4, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(t.myBooks,
                  style: DbType.titleLg.copyWith(color: c.text, fontSize: 17))),
          if (!kIsWeb)
            FilledButton.icon(
              onPressed: _uploading ? null : () => _addBook(t),
              icon: _uploading
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(LucideIcons.plus, size: 18),
              label: Text(t.addBook),
            ),
        ]),
        const SizedBox(height: 4),
        Text(_mine.isEmpty ? t.noMine : t.myBooksSub,
            style: TextStyle(
                color: c.text.withValues(alpha: 0.6), fontSize: 12.5)),
        const SizedBox(height: 8),
        for (final b in _mine)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                  child: Text('${b['kind']}'.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w800))),
              title: Text('${b['title']}',
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(((b['progress_pct'] as num?)?.toInt() ?? 0) > 0
                  ? t.percentRead((b['progress_pct'] as num).toInt())
                  : t.startReading),
              trailing: IconButton(
                  tooltip: t.remove,
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: () => _removeBook(b, t)),
              onTap: () async {
                await Navigator.pushNamed(context, '/library/mine',
                    arguments: {'bookId': '${b['id']}'});
                _loadMine();
              },
            ),
          ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final b = await _api.myPurchases();
      if (!mounted) return;
      setState(() {
        _books = b;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(t.t('marketplace.library')),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.heart),
            tooltip: t.t('marketplace.wishlist'),
            onPressed: () => Navigator.pushNamed(
              context,
              '/marketplace/wishlist',
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.store),
            tooltip: t.t('nav.marketplace'),
            onPressed: () => Navigator.pushNamed(
              context,
              '/marketplace/books',
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([_load(), _loadMine()]);
        },
        child: ListView(children: [
          _mineShelf(LibText(lang), c),
          if (_books.isNotEmpty) _filters(LibText(lang)),
          AnimatedSwitcher(
            duration: DbMotion.base,
            switchInCurve: DbMotion.easeOut,
            switchOutCurve: DbMotion.easeIn,
            child: _loading
                ? const Padding(
                    key: ValueKey('loading'),
                    padding: EdgeInsets.all(DbSpace.x5),
                    child: DbListSkeleton(rows: 6))
                : _error
                    ? DbEmptyState(
                        key: const ValueKey('error'),
                        icon: LucideIcons.alertCircle,
                        title: t.t('common.error'),
                        actionLabel: t.t('common.retry'),
                        onAction: _load,
                      )
                    : _books.isEmpty
                        ? DbEmptyState(
                            key: const ValueKey('empty'),
                            icon: LucideIcons.bookOpen,
                            title: t.t('marketplace.libraryEmpty'),
                            actionLabel:
                                lang == 'ar' ? 'تصفّح الكتب' : 'Browse books',
                            onAction: () => Navigator.pushNamed(
                              context,
                              '/marketplace/books',
                            ),
                          )
                        : GridView.builder(
                            key: const ValueKey('loaded'),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(DbSpace.x4),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: DbSpace.x3 + 2,
                              crossAxisSpacing: DbSpace.x3 + 2,
                              childAspectRatio: 0.62,
                            ),
                            itemCount: _shown.length,
                            itemBuilder: (_, i) => Stack(children: [
                              Positioned.fill(
                                child: BookCard(
                                  book: _shown[i],
                                  lang: lang,
                                  freeLabel: t.t('marketplace.free'),
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    '/marketplace/book',
                                    arguments: {
                                      'bookId': _shown[i]['id'].toString()
                                    },
                                  ),
                                ),
                              ),
                              PositionedDirectional(
                                top: 6,
                                start: 6,
                                child: FilledButton.tonalIcon(
                                  style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8)),
                                  onPressed: _schoolImportsLoading ||
                                          _schoolImportBusy != null
                                      ? null
                                      : () => _toggleSchoolBook(_shown[i]),
                                  icon: Icon(
                                      _schoolBooks.contains(
                                              _shown[i]['id'].toString())
                                          ? Icons.check
                                          : Icons.school_outlined,
                                      size: 16),
                                  label: Text(
                                      _schoolImportsError
                                          ? (lang == 'ar'
                                              ? 'إعادة المحاولة'
                                              : 'Retry')
                                          : _schoolBooks.contains(
                                                  _shown[i]['id'].toString())
                                              ? (lang == 'ar'
                                                  ? 'إزالة من الصف'
                                                  : 'Remove from class')
                                              : (lang == 'ar'
                                                  ? 'إضافة للصف'
                                                  : 'Add to class'),
                                      style: const TextStyle(fontSize: 11)),
                                ),
                              ),
                              PositionedDirectional(
                                bottom: 6,
                                end: 6,
                                child: IconButton.filledTonal(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: LibText(lang).removeBook,
                                  icon: const Icon(LucideIcons.x, size: 16),
                                  onPressed: () =>
                                      _hideBook(_shown[i], LibText(lang)),
                                ),
                              ),
                            ]),
                          ),
          ),
          Padding(
            padding: const EdgeInsets.all(DbSpace.x4),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextButton(
                  onPressed: _toggleRemoved,
                  child: Text(LibText(lang).removedBooks)),
              if (_showRemoved && _removed.isEmpty)
                Text(LibText(lang).noRemoved),
              if (_showRemoved)
                for (final b in _removed)
                  ListTile(
                    title: Text(MarketplaceApi.localized(b, 'title', lang),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: TextButton(
                        onPressed: () => _restoreBook(b),
                        child: Text(LibText(lang).restore)),
                  ),
            ]),
          ),
        ]),
      ),
    );
  }
}
