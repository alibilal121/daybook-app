import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/auth/session_token_store.dart';
import '../../../core/i18n/l10n.dart';
import '../../../widgets/db/db.dart';
import 'lesson_screen.dart';
import '../school_exam_navigation.dart';
import 'package:provider/provider.dart';
import '../../../core/network/connectivity_service.dart';

/// Uses the real React lesson route for visual and behavioral parity with web.
/// Only a signed-in, online student can use the website; the existing native
/// lesson renderer remains available when a website session cannot be opened.
class LessonWebViewScreen extends StatefulWidget {
  const LessonWebViewScreen(
      {super.key,
      required this.lessonId,
      this.baseUrl,
      this.schoolExams = false,
      this.examHistory = false,
      this.schoolReview = false});

  final String lessonId;
  final bool schoolExams;
  final bool examHistory;
  final bool schoolReview;
  final String? baseUrl;

  @override
  State<LessonWebViewScreen> createState() => _LessonWebViewScreenState();
}

class _LessonWebViewScreenState extends State<LessonWebViewScreen> {
  WebViewController? _controller;
  bool _loading = true;
  bool _failed = false;
  bool _initialized = false;
  bool _lessonReady = false;
  bool _closing = false;
  Color? _bookHeaderColor;

  static final Uri _origin = Uri.parse('https://erydu.com');

  bool get _schoolTool => widget.schoolExams || widget.schoolReview;

  Uri get _lessonUri => _origin.replace(
        path: widget.schoolReview
            ? '/school/review'
            : widget.schoolExams
                ? (widget.examHistory
                    ? '/school/exam-history'
                    : '/school/mock-exams')
                : '/school/lessons/${Uri.encodeComponent(widget.lessonId)}',
      );

  bool _isReactLessonUrl(String url) {
    final uri = Uri.tryParse(url);
    if (widget.schoolReview) {
      return SchoolExamNavigation.allowsReview(url);
    }
    if (widget.schoolExams) {
      return SchoolExamNavigation.allows(url);
    }
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host == _origin.host &&
        uri.pathSegments.length >= 3 &&
        uri.pathSegments[0] == 'school' &&
        uri.pathSegments[1] == 'lessons' &&
        uri.pathSegments[2].isNotEmpty;
  }

  void _handleWebNavigation(String url) {
    if (!_lessonReady || _closing || !mounted) return;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host != _origin.host) {
      return;
    }
    // The website close/finish flow must return to Flutter, not React.
    if (!_isReactLessonUrl(url)) _closeLesson();
  }

  void _closeLesson() {
    if (_closing || !mounted) return;
    _closing = true;
    if (_schoolTool) {
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _examBack() async {
    final controller = _controller;
    if (controller == null || _failed || !_lessonReady) {
      _closeLesson();
      return;
    }
    try {
      final url = await controller.currentUrl();
      if (widget.schoolReview) {
        if (url != null && Uri.parse(url).path == '/school/review') {
          final handled = await controller.runJavaScriptReturningResult(
              "!window.dispatchEvent(new Event('erydu:review-back', {cancelable:true}))");
          if (handled != true && handled != 'true') _closeLesson();
        } else {
          await controller.loadRequest(_origin.replace(path: '/school/review'));
        }
        return;
      }
      if (url != null && SchoolExamNavigation.isRunner(url)) {
        await controller.runJavaScript(
            "window.dispatchEvent(new Event('erydu:exam-back'))");
      } else if (url != null &&
          SchoolExamNavigation.allows(url) &&
          Uri.parse(url).path != '/school/mock-exams') {
        await controller
            .loadRequest(_origin.replace(path: '/school/mock-exams'));
      } else {
        _closeLesson();
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _installRouteBridge(WebViewController controller) async {
    await controller.runJavaScript('window.__eryduExamMode=$_schoolTool;');
    // React Router performs in-page history navigation without page reloads.
    await controller.runJavaScript(r"""
      (() => {
        if (window.__eryduFlutterLessonRouteBridge) return;
        window.__eryduFlutterLessonRouteBridge = true;
        const report = () => {
          try { window.EryduLessonRoute.postMessage(location.href); } catch (_) {}
        };
        for (const name of ['pushState', 'replaceState']) {
          const original = history[name];
          history[name] = function(...args) {
            const result = original.apply(this, args);
            queueMicrotask(report);
            return result;
          };
        }
        window.addEventListener('popstate', report);
        window.addEventListener('hashchange', report);
        let readySent=false, frameReady=false;
        const ready=()=>{
          if(readySent)return;
          if(window.__eryduExamMode) {
            const root=document.getElementById('root');
            if(root?.textContent.trim()&&!root.querySelector('.animate-spin,.animate-pulse')) {readySent=true;window.EryduLessonReady.postMessage('ready')}
            return;
          }
          const content=document.querySelector('.school-lesson-content');
          if(!content)return;
          const surface=document.querySelector('.school-lesson-surface');
          if(content.querySelector('iframe[data-school-book-frame]')&&!frameReady&&!surface?.style.getPropertyValue('--school-book-bg'))return;
          readySent=true;window.EryduLessonReady.postMessage('ready');
        };
        window.addEventListener('message',e=>{
          if(e.data?.type==='school:ready' && [...document.querySelectorAll('iframe[data-school-book-frame]')].some(f=>f.contentWindow===e.source)){frameReady=true;ready()}
        });
        new MutationObserver(ready).observe(document.body,{childList:true,subtree:true});ready();
        // Error screens must remain usable if a lesson cannot finish loading.
        setTimeout(()=>{if(!readySent){readySent=true;window.EryduLessonReady.postMessage('ready')}},12000);

        const surface = () => {
          const root=document.querySelector('.school-lesson-surface');
          if(!root)return;
          const value=getComputedStyle(root).getPropertyValue('--school-book-header-bg').trim();
          const probe=document.createElement('span');probe.style.color=value;document.body.append(probe);
          const rgb=getComputedStyle(probe).color.match(/\d+/g);probe.remove();
          if(value&&rgb&&rgb.length>=3)try{window.EryduLessonSurface.postMessage(JSON.stringify(rgb.slice(0,3).map(Number)))}catch(_){}
        };
        let timer;new MutationObserver(()=>{clearTimeout(timer);timer=setTimeout(surface,80)}).observe(document.documentElement,{subtree:true,attributes:true,attributeFilter:['style','class','data-theme']});surface();
      })();
    """);
  }

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    if (!_schoolTool && !context.read<ConnectivityService>().isOnline) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    final token = SessionTokenStore.instance.token;
    if (token == null || token.isEmpty || kIsWeb) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    final controller = WebViewController();
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel('EryduLessonSurface',
          onMessageReceived: (message) {
        try {
          final rgb = jsonDecode(message.message);
          if (rgb is List &&
              rgb.length == 3 &&
              rgb.every((v) => v is int && v >= 0 && v <= 255) &&
              mounted) {
            final color = Color.fromARGB(
                255, rgb[0] as int, rgb[1] as int, rgb[2] as int);
            if (color != _bookHeaderColor) {
              setState(() => _bookHeaderColor = color);
            }
          }
        } catch (_) {}
      })
      ..addJavaScriptChannel('EryduLessonReady', onMessageReceived: (message) {
        if (mounted && message.message == 'ready' && _loading) {
          setState(() => _loading = false);
        }
      })
      ..addJavaScriptChannel('EryduLessonRoute', onMessageReceived: (message) {
        _handleWebNavigation(message.message);
      })
      ..setNavigationDelegate(NavigationDelegate(
        onUrlChange: (change) {
          if (change.url != null) _handleWebNavigation(change.url!);
        },
        onNavigationRequest: (request) {
          final uri = Uri.tryParse(request.url);
          if (uri == null) return NavigationDecision.prevent;
          if (!request.isMainFrame) return NavigationDecision.navigate;
          if (uri.scheme == 'about') return NavigationDecision.navigate;
          if (uri.scheme == 'https' && uri.host == _origin.host) {
            if (_lessonReady && !_isReactLessonUrl(request.url)) {
              _closeLesson();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          }
          if (uri.scheme == 'https' || uri.scheme == 'mailto') {
            launchUrl(uri, mode: LaunchMode.externalApplication);
          }
          return NavigationDecision.prevent;
        },
        onPageFinished: (url) async {
          if (!mounted || _failed || !identical(_controller, controller)) {
            return;
          }
          if (!_initialized) {
            _initialized = true;
            try {
              // First load gives WKWebView an actual erydu.com origin, so
              // browser storage belongs to the website rather than about:blank.
              await controller.runJavaScript('''
                localStorage.setItem('token', ${jsonEncode(token)});
                localStorage.setItem('lang', ${jsonEncode(Localizations.localeOf(context).languageCode)});
                ${_schoolTool ? "localStorage.setItem('daybook:theme', '${Theme.of(context).brightness == Brightness.dark ? 'dark' : 'light'}');" : ''}
              ''');
              await controller.loadRequest(_lessonUri);
            } catch (e) {
              debugPrint(
                  '[school-web] session initialization failed: ${e.runtimeType}');
              if (mounted) setState(() => _failed = true);
            }
          } else if (mounted) {
            _lessonReady = true;
            try {
              await _installRouteBridge(controller);
            } catch (e) {
              debugPrint('[school-web] lesson setup: ${e.runtimeType}');
            }
            // Keep the one native skeleton until React and its book frame are ready.
          }
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame != true ||
              !mounted ||
              !identical(_controller, controller) ||
              error.errorCode == -999) {
            return;
          }
          debugPrint('[school-web] page failed: ${error.errorCode}');
          setState(() => _failed = true);
        },
      ));
    _controller = controller;
    if (mounted) setState(() {});
    // Fetch the origin before opening the protected React route. Never put a
    // bearer token in a URL, query string, or request log.
    await controller.loadRequest(_origin);
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null && _initialized) {
      // Best-effort cleanup of web session when leaving the lesson.
      controller
          .runJavaScript('localStorage.removeItem("token")')
          .catchError((Object _) {});
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed && _schoolTool) {
      return Scaffold(
          appBar: AppBar(
              title: Text(context
                  .t(widget.schoolReview ? 'nav.review' : 'page.mockExams'))),
          body: DbEmptyState(
              icon: Icons.wifi_off,
              title: context.t(widget.schoolReview
                  ? 'auto.couldnt_load_your_review_queue'
                  : 'auto.couldnt_load_mock_exams'),
              body: context.t('auto.check_your_connection_and_try_again'),
              actionLabel: context.t('common.retry'),
              onAction: () {
                setState(() {
                  _failed = false;
                  _initialized = false;
                  _loading = true;
                  _lessonReady = false;
                });
                _open();
              }));
    }
    if (_failed) {
      return LessonScreen(lessonId: widget.lessonId);
    }
    final headerColor =
        _bookHeaderColor ?? Theme.of(context).scaffoldBackgroundColor;
    return PopScope(
      canPop: !_schoolTool || _closing,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _schoolTool) _examBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: headerColor.computeLuminance() < 0.5
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
          // React owns its own header and close button, with no Flutter gutters.
          backgroundColor: headerColor,
          body: SafeArea(
            left: false,
            right: false,
            bottom: true,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_controller case final controller?)
                  WebViewWidget(controller: controller),
                if (_loading)
                  ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: const DbLessonShimmer(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
