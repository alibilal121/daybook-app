import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/i18n/l10n.dart';
import '../../../../widgets/db/db.dart';
import '../../models/school_models.dart';
import '../renderers/renderer_registry.dart';
import 'lesson_document.dart';
import 'specialized_lesson_layout.dart';

/// An answer coming out of a layout lesson, inline or from a native sheet.
class LessonBlockAnswer {
  const LessonBlockAnswer({
    required this.blockKey,
    required this.isCorrect,
    required this.score,
    required this.answerJson,
  });

  final String blockKey;
  final bool isCorrect;
  final double score;
  final Map<String, dynamic> answerJson;
}

/// Renders a custom-layout lesson (layout.html + layout.css) locally.
///
/// The page is built on the device from data the app already downloaded, so
/// there is no React boot, no token hand-off and no website chrome.
///
/// * Text, media, quizzes and true/false render inside the page.
/// * Every other block type (games, matching, writing…) shows a card that
///   opens the app's native renderer in a bottom sheet, so all 30+ existing
///   Flutter renderers work inside layout lessons with no extra code.
/// * Answers flow to [onAnswer]; the parent saves them and drives progress.
class LessonLayoutView extends StatefulWidget {
  const LessonLayoutView({
    super.key,
    required this.lessonId,
    required this.title,
    required this.layout,
    this.physicsBook,
    required this.blocks,
    required this.initialAnswers,
    required this.lang,
    required this.keyOf,
    required this.isInteractive,
    required this.onAnswer,
    this.onOpenLesson,
  });

  final String lessonId;
  final String title;
  final LessonLayout layout;
  final Map<String, dynamic>? physicsBook;
  final List<SchoolBlock> blocks;

  /// Saved answers keyed by block key: `{is_correct, answer_json}`.
  /// Read once when the page is built.
  final Map<String, Map<String, dynamic>> initialAnswers;
  final String lang;
  final String Function(SchoolBlock block) keyOf;
  final bool Function(SchoolBlock block) isInteractive;
  final ValueChanged<LessonBlockAnswer> onAnswer;

  /// Called when the layout links to another lesson.
  final ValueChanged<String>? onOpenLesson;

  @override
  State<LessonLayoutView> createState() => _LessonLayoutViewState();
}

class _LessonLayoutViewState extends State<LessonLayoutView> {
  WebViewController? _controller;
  File? _localDocument;
  String? _html;
  bool _ready = false;
  bool _failed = false;
  bool _documentRequested = false;
  int _generation = 0;
  Timer? _readyFallback;
  Timer? _loadingDeadline;

  late final Map<String, SchoolBlock> _blocksByKey;
  late final Set<String> _interactiveKeys;
  late final Map<String, Map<String, dynamic>> _answers;

  bool get _isAr => widget.lang == 'ar';

  int get _remaining =>
      _interactiveKeys.where((k) => !_answers.containsKey(k)).length;

  @override
  void initState() {
    super.initState();
    _blocksByKey = {for (final b in widget.blocks) widget.keyOf(b): b};
    _interactiveKeys = {
      for (final b in widget.blocks)
        if (widget.isInteractive(b)) widget.keyOf(b),
    };
    _answers = {
      for (final e in widget.initialAnswers.entries)
        e.key: Map<String, dynamic>.from(e.value),
    };
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_documentRequested) {
      _documentRequested = true;
      _buildDocument();
    }
  }

  @override
  void dispose() {
    _readyFallback?.cancel();
    _loadingDeadline?.cancel();
    final document = _localDocument;
    if (document != null) {
      unawaited(document.delete().catchError((Object _) => document));
    }
    super.dispose();
  }

  // ── Document ───────────────────────────────────────────────────────────

  String? _preparedMathDocument;

  String? get _mathDocumentHtml {
    if (!RegExp(r'^<div data-math-lesson="lesson-\d{2}"></div>')
        .hasMatch(widget.layout.html)) {
      return null;
    }
    for (final block in widget.blocks) {
      final document = block.props['mathematicsDocumentHtml'];
      if (document is String &&
          document.toLowerCase().startsWith('<!doctype html>')) {
        return document;
      }
    }
    return null;
  }

  Future<void> _buildDocument() async {
    if (_mathDocumentHtml != null) {
      final palette = jsonDecode(await rootBundle.loadString(
          'assets/lesson_shell/mathlab-palette.json')) as Map<String, dynamic>;
      if (!mounted) return;
      final theme =
          Theme.of(context).brightness == Brightness.dark ? 'dark' : 'light';
      final script =
          (palette['fn'] as String).replaceAll('</script', '<\\/script');
      _preparedMathDocument = _mathDocumentHtml!
          .replaceFirst('</head>',
              '<style>${palette['css']} body>header.bar{display:none!important}.ml-progress{display:none!important}</style></head>')
          .replaceFirst(
              '</body>',
              '<script>document.documentElement.dataset.theme="$theme";($script)();'
                  r'''
          try { const color=localStorage.getItem('erydu:math-palette')||'1';window.postMessage({type:'erydu:palette',palette:color},'*'); } catch (_) {}
          addEventListener('message',e=>{if(e.source!==window)return;if(e.data?.type==='erydu:palette-select')try{localStorage.setItem('erydu:math-palette',e.data.palette)}catch(_){}});
        '''
                  '</script></body>');
      if (mounted) setState(() => _html = 'math-document');
      return;
    }
    final primary = DbColors.of(context).primary;
    try {
      final prepared = await prepareSchoolPage(
        layout: widget.layout,
        blocks: widget.blocks,
        physicsBook: widget.physicsBook,
      );
      if (!mounted) return;
      final shellBlocks = [
        for (final b in prepared.blocks)
          LessonShellBlock(
            id: b.id,
            key: widget.keyOf(b),
            type: normalizeBlockType(b.type),
            props: b.props,
            interactive: widget.isInteractive(b),
            label: activityLabel(b.type, isAr: _isAr),
          ),
      ];
      final html = await LessonDocument.build(
        title: widget.title,
        layout: prepared.layout,
        blocks: shellBlocks,
        extraScript: prepared.script,
        answers: _answers,
        lang: widget.lang,
        primary: primary,
        mediaBaseUrl: AppConfig.mediaBaseUrl,
      );
      if (!mounted) return;
      setState(() => _html = html);
    } catch (e, st) {
      debugPrint('[lesson-layout] could not build page: $e\n$st');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _retry() {
    _readyFallback?.cancel();
    _loadingDeadline?.cancel();
    setState(() {
      _failed = false;
      _ready = false;
      _html = null;
      _controller = null;
      _generation++;
    });
    _buildDocument();
  }

  void _markReady() {
    _readyFallback?.cancel();
    _loadingDeadline?.cancel();
    if (!_ready && mounted) setState(() => _ready = true);
  }

  // ── Bridge ─────────────────────────────────────────────────────────────

  void _onBridgeMessage(List<dynamic> args) {
    if (args.isEmpty || args.first is! Map) return;
    final msg = Map<String, dynamic>.from(args.first as Map);
    switch (msg['type']) {
      case 'ready':
        _markReady();
      case 'answer':
        _onInlineAnswer(msg);
      case 'open':
        _openActivity(msg['key']?.toString());
      case 'link':
        _openExternal(Uri.tryParse(msg['url']?.toString() ?? ''));
      case 'lesson':
        _openLesson(msg['id']?.toString());
      case 'error':
        debugPrint('[lesson-layout] page error: ${msg['message']}');
    }
  }

  void _onInlineAnswer(Map<String, dynamic> msg) {
    final key = msg['key']?.toString();
    if (key == null || !_blocksByKey.containsKey(key)) return;
    final answer = msg['answer'];
    _record(
      LessonBlockAnswer(
        blockKey: key,
        isCorrect: msg['isCorrect'] == true,
        score: (msg['score'] as num?)?.toDouble() ?? 0,
        answerJson: answer is Map
            ? Map<String, dynamic>.from(answer)
            : <String, dynamic>{},
      ),
      fromPage: true,
    );
  }

  void _record(LessonBlockAnswer answer, {required bool fromPage}) {
    final key = answer.blockKey;
    if (!fromPage) {
      _runJs('window.DaybookLesson&&DaybookLesson.markAnswered('
          '${jsonEncode(key)},${answer.isCorrect})');
    }
    // Non-interactive blocks (e.g. flashcards) only get the visual "done";
    // same rule as the native lesson list.
    if (!_interactiveKeys.contains(key) || _answers.containsKey(key)) return;

    setState(() => _answers[key] = {
          'is_correct': answer.isCorrect,
          'answer_json': answer.answerJson,
        });
    answer.isCorrect
        ? HapticFeedback.lightImpact()
        : HapticFeedback.mediumImpact();
    widget.onAnswer(answer);
  }

  Future<void> _runJs(String source) async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.runJavaScript(source);
    } catch (e) {
      debugPrint('[lesson-layout] js call failed: $e');
    }
  }

  void _scrollToNext() =>
      _runJs('window.DaybookLesson&&DaybookLesson.scrollToNext()');

  void _openLesson(String? id) {
    if (id == null || id.isEmpty || id == widget.lessonId) return;
    widget.onOpenLesson?.call(id);
  }

  Future<void> _openExternal(Uri? uri) async {
    if (uri == null) return;
    if (!const {'http', 'https', 'mailto', 'tel'}.contains(uri.scheme)) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('[lesson-layout] could not open $uri: $e');
    }
  }

  Future<void> _openActivity(String? rawKey) async {
    if (rawKey == null) return;
    final String key = rawKey;
    final block = _blocksByKey[key];
    if (block == null || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: DbColors.of(context).surface,
      builder: (_) => _ActivitySheet(
        title: activityLabel(block.type, isAr: _isAr),
        block: block,
        lang: widget.lang,
        initiallyLocked: _answers.containsKey(key),
        doneLabel: _isAr ? 'تم' : context.t('common.done'),
        onAnswer: (isCorrect, score, answerJson) => _record(
          LessonBlockAnswer(
            blockKey: key,
            isCorrect: isCorrect,
            score: score,
            answerJson: answerJson,
          ),
          fromPage: false,
        ),
      ),
    );
  }

  // ── Navigation guard ───────────────────────────────────────────────────

  bool _isLocalDocumentRequest(Uri uri) {
    final document = _localDocument?.uri;
    // replace(fragment: '') keeps a trailing '#', so it rejects the initial
    // file URL. Compare the actual local file identity, allowing anchors.
    return document != null &&
        uri.scheme == 'file' &&
        uri.host == document.host &&
        uri.path == document.path &&
        !uri.hasQuery;
  }

  NavigationDecision _onNavigation(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    if (!request.isMainFrame) return NavigationDecision.navigate;
    // Block script-scheme main-frame navigations, even when generated HTML
    // happens to contain a javascript: link. Activity events use the bridge.
    if (uri.scheme == 'javascript') return NavigationDecision.prevent;
    if (_isLocalDocumentRequest(uri)) {
      return NavigationDecision.navigate;
    }
    if (const {'about', 'data', 'blob'}.contains(uri.scheme)) {
      return NavigationDecision.navigate;
    }
    final base = Uri.parse(LessonDocument.baseUrlFor(widget.lessonId));
    if (uri.host == base.host && uri.path == base.path) {
      return NavigationDecision.navigate;
    }
    final lesson = RegExp(r'^/school/lessons/([^/]+)/?$').firstMatch(uri.path);
    if (uri.host == base.host && lesson != null) {
      _openLesson(Uri.decodeComponent(lesson.group(1)!));
    } else {
      _openExternal(uri);
    }
    return NavigationDecision.prevent;
  }

  // ── UI ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final html = _html;
    return ColoredBox(
      color: c.surface,
      child: Stack(
        children: [
          if (html != null && !_failed)
            Positioned.fill(
              child: KeyedSubtree(
                key: ValueKey(_generation),
                child: _webView(context, html),
              ),
            ),
          if (!_ready && !_failed)
            Positioned.fill(
              child: ColoredBox(
                  color: c.surface,
                  child: const DbLessonShimmer(showHeader: false)),
            ),
          if (_failed)
            Positioned.fill(
              child: ColoredBox(
                color: c.surface,
                child: DbEmptyState(
                  icon: LucideIcons.cloudOff,
                  title: _isAr
                      ? 'تعذّر عرض الدرس'
                      : context.t('auto.couldnt_show_this_lesson'),
                  body: _isAr
                      ? 'تحقّق من اتصالك ثم أعد المحاولة.'
                      : context.t('auto.check_your_connection_then_try_again'),
                  actionLabel:
                      _isAr ? 'إعادة المحاولة' : context.t('common.retry'),
                  onAction: _retry,
                ),
              ),
            ),
          _nextQuestionPill(context, c),
        ],
      ),
    );
  }

  Widget _webView(BuildContext context, String html) {
    return WebViewWidget(
      controller: _controller ??= _createWebView(html),
    );
  }

  WebViewController _createWebView(String html) {
    _loadingDeadline?.cancel();
    _loadingDeadline = Timer(const Duration(seconds: 15), () {
      if (mounted && !_ready && !_failed) {
        setState(() => _failed = true);
      }
    });
    final mathDocument = _preparedMathDocument ?? _mathDocumentHtml;
    if (mathDocument != null) {
      final controller = WebViewController();
      controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.transparent)
        ..setNavigationDelegate(NavigationDelegate(
          onNavigationRequest: (request) => request.url == 'about:blank' ||
                  request.url == 'https://math-lesson.invalid/' ||
                  _isLocalDocumentRequest(Uri.parse(request.url))
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onPageFinished: (_) => _markReady(),
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() => _failed = true);
            }
          },
        ));
      unawaited(_loadDocument(controller, mathDocument,
          baseUrl: 'https://math-lesson.invalid/'));
      return controller;
    }
    final controller = WebViewController();
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..enableZoom(false)
      ..addJavaScriptChannel('DaybookBridge', onMessageReceived: (message) {
        try {
          _onBridgeMessage([jsonDecode(message.message)]);
        } catch (error) {
          debugPrint('[lesson-layout] bridge payload error: $error');
        }
      })
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: _onNavigation,
        onPageFinished: (_) {
          // Flush the lesson shell's queued events after the native channel
          // exists (same semantics as its previous plugin-ready event).
          controller.runJavaScript(
              "window.dispatchEvent(new Event('flutterInAppWebViewPlatformReady'))");
          _readyFallback?.cancel();
          _readyFallback =
              Timer(const Duration(milliseconds: 2500), _markReady);
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame != true) return;
          if (mounted) setState(() => _failed = true);
        },
      ));
    unawaited(_loadDocument(controller, html));
    return controller;
  }

  Future<void> _loadDocument(WebViewController controller, String html,
      {String? baseUrl}) async {
    try {
      if (html.contains('file://')) {
        // WKWebView cannot read device files from a synthetic HTTPS origin.
        // A local document grants read access to its Documents directory,
        // which also contains the downloaded lesson_media files.
        final docs = await getApplicationDocumentsDirectory();
        if (!mounted) return;
        final file =
            File('${docs.path}/school_view_${identityHashCode(this)}.html');
        _localDocument = file;
        await file.writeAsString(html, flush: true);
        if (!mounted) return;
        await controller.loadFile(file.path);
      } else {
        await controller.loadHtmlString(html,
            baseUrl: baseUrl ?? LessonDocument.baseUrlFor(widget.lessonId));
      }
    } catch (error) {
      debugPrint('[lesson-layout] local document failed: $error');
      if (mounted) setState(() => _failed = true);
    }
  }

  Widget _nextQuestionPill(BuildContext context, DbColors c) {
    final remaining = _remaining;
    final show = _ready && !_failed && remaining > 0;
    final label = _isAr
        ? (remaining == 1 ? 'بقي سؤال واحد' : 'بقي $remaining أسئلة')
        : (remaining == 1 ? '1 question left' : '$remaining questions left');

    return PositionedDirectional(
      end: DbSpace.x4,
      bottom: DbSpace.x4 + MediaQuery.paddingOf(context).bottom,
      child: IgnorePointer(
        ignoring: !show,
        child: AnimatedSlide(
          offset: show ? Offset.zero : const Offset(0, 1.5),
          duration: DbMotion.base,
          curve: DbMotion.easeOut,
          child: AnimatedOpacity(
            opacity: show ? 1 : 0,
            duration: DbMotion.base,
            child: Semantics(
              button: true,
              label: label,
              child: Material(
                color: c.primary,
                shape: const StadiumBorder(),
                elevation: 3,
                shadowColor: Colors.black26,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _scrollToNext,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.arrowDown,
                            size: 16, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: DbType.caption.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Native sheet for blocks the page doesn't render itself ───────────────

class _ActivitySheet extends StatefulWidget {
  const _ActivitySheet({
    required this.title,
    required this.block,
    required this.lang,
    required this.initiallyLocked,
    required this.doneLabel,
    required this.onAnswer,
  });

  final String title;
  final SchoolBlock block;
  final String lang;
  final bool initiallyLocked;
  final String doneLabel;
  final void Function(
      bool isCorrect, double score, Map<String, dynamic> answerJson) onAnswer;

  @override
  State<_ActivitySheet> createState() => _ActivitySheetState();
}

class _ActivitySheetState extends State<_ActivitySheet> {
  late bool _locked = widget.initiallyLocked;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final rtl = widget.lang == 'ar' || widget.lang == 'ku';
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    DbSpace.x5, 0, DbSpace.x5, DbSpace.x3),
                child: Text(
                  widget.title,
                  style: DbType.titleLg.copyWith(color: c.text),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                      DbSpace.x4, 0, DbSpace.x4, DbSpace.x4),
                  child: buildRenderer(
                    templateCode: widget.block.type,
                    payload: widget.block.props,
                    lang: widget.lang,
                    locked: _locked,
                    onAnswer: ({
                      required bool isCorrect,
                      required double score,
                      required Map<String, dynamic> answerJson,
                      int? distractorIndex,
                    }) {
                      if (_locked) return;
                      setState(() => _locked = true);
                      widget.onAnswer(isCorrect, score, answerJson);
                    },
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      DbSpace.x4, DbSpace.x2, DbSpace.x4, DbSpace.x4),
                  child: DbButton(
                    label: widget.doneLabel,
                    expand: true,
                    variant: _locked
                        ? DbButtonVariant.primary
                        : DbButtonVariant.secondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
