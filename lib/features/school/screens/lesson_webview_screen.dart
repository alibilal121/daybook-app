import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../widgets/db/db.dart';
import '../../adventure/services/token_bridge.dart';

/// Renders a custom-layout school lesson inside the React app.
/// Same auth pattern as AdventureWebViewScreen — the JWT is injected into
/// localStorage before the page boots, so React sees the user already logged in.
///
/// Not available on Flutter Web (webview_flutter has no web target).
/// On web the caller should fall back to the native LessonScreen — the
/// subject page's onTap already handles that.
class LessonWebViewScreen extends StatefulWidget {
  const LessonWebViewScreen({
    super.key,
    required this.lessonId,
    this.baseUrl = 'https://realtime.erydu.com/app',
  });

  final String lessonId;
  final String baseUrl;

  @override
  State<LessonWebViewScreen> createState() => _LessonWebViewScreenState();
}

class _LessonWebViewScreenState extends State<LessonWebViewScreen> {
  WebViewController? _controller;
  bool _ready = false;
  bool _popped = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _error = 'Custom lesson view is only available in the iOS / Android app.';
      return;
    }
    _init();
  }

  Future<void> _init() async {
    try {
      final token = await TokenBridge.read();

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..addJavaScriptChannel(
          'LessonBridge',
          onMessageReceived: (msg) {
            debugPrint('[lesson-webview] bridge: ${msg.message}');
            if (msg.message.contains('finished') && !_popped) {
              _popped = true;
              Navigator.of(context).pop();
            }
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (p) {
              if (p == 100 && !_ready && mounted) {
                setState(() => _ready = true);
              }
            },
            onWebResourceError: (e) {
              debugPrint('[lesson-webview] error: ${e.description}');
            },
            onNavigationRequest: (req) {
              final url = req.url;
              if (url.contains('#/school/lessons/')) {
                return NavigationDecision.navigate;
              }
              if (url.contains('#/school')) {
                if (!_popped) {
                  _popped = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) Navigator.of(context).pop();
                  });
                }
                return NavigationDecision.prevent;
              }
              return NavigationDecision.navigate;
            },
          ),
        );

      if (token != null) {
        await controller.runJavaScript('''
          try {
            localStorage.setItem('token', '$token');
            localStorage.setItem('auth_token', '$token');
          } catch (e) { console.log('token inject failed', e); }
        ''');
      }

      await controller.loadRequest(
        Uri.parse('${widget.baseUrl}/#/school/lessons/${widget.lessonId}'),
      );

      if (mounted) setState(() => _controller = controller);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    if (_error != null) {
      return Scaffold(
        backgroundColor: c.surface,
        appBar: AppBar(
          backgroundColor: c.surface,
          elevation: 0,
          foregroundColor: c.text,
          leading: IconButton(
            icon: const Icon(LucideIcons.x),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: DbEmptyState(
          icon: LucideIcons.info,
          title: _error!,
          actionLabel: 'Close',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    final controller = _controller;
    if (controller == null) {
      return Scaffold(
        backgroundColor: c.surface,
        body: const Center(child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm)),
      );
    }

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        foregroundColor: c.text,
        leading: IconButton(
          icon: const Icon(LucideIcons.x),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Lesson'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            tooltip: 'Reload',
            onPressed: () => controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: controller),
          if (!_ready)
            ColoredBox(
              color: c.surface,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm),
                    const SizedBox(height: DbSpace.x4),
                    Text('Loading lesson…',
                        style: DbType.body.copyWith(color: c.textMuted)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
