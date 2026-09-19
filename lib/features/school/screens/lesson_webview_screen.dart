import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
    if (_error != null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: const Color(0xFF18181B),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.info_outline,
                    size: 40, color: Color(0xFF71717A)),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF52525B)),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final controller = _controller;
    if (controller == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF10B981)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF18181B),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Lesson'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: () => controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: controller),
          if (!_ready)
            const ColoredBox(
              color: Colors.white,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF10B981)),
                    SizedBox(height: 16),
                    Text('Loading lesson…',
                        style: TextStyle(
                            color: Color(0xFF52525B),
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
