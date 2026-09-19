import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../adventure/services/token_bridge.dart';

/// Renders a custom-layout school lesson inside the React app.
/// Same auth pattern as AdventureWebViewScreen — the JWT is injected into
/// localStorage before the page boots, so React sees the user already logged in.
///
/// Use for lessons with `has_custom_layout: true`. Block-based lessons
/// without a custom layout stay native (LessonScreen).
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
  late final WebViewController _controller;
  bool _ready = false;
  String? _token;
  bool _popped = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _token = await TokenBridge.read();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel(
        'LessonBridge',
        onMessageReceived: (msg) {
          debugPrint('[lesson-webview] bridge: ${msg.message}');
          // Message format expected: {"action": "...", "payload": {...}}
          // When React signals the lesson is done, pop back with the result.
          if (msg.message.contains('finished') && !_popped) {
            _popped = true;
            Navigator.of(context).pop();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (p == 100 && !_ready && mounted) setState(() => _ready = true);
          },
          onWebResourceError: (e) {
            debugPrint('[lesson-webview] error: ${e.description}');
          },
          onNavigationRequest: (req) {
            // Intercept navigation away from the lesson (React's back-to-subjects
            // or next-lesson which swaps the URL). Pop back to native when it happens.
            final url = req.url;
            if (url.contains('#/school/lessons/')) {
              return NavigationDecision.navigate;
            }
            if (url.contains('#/school/') || url.contains('#/school')) {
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

    // Inject token before React boots
    if (_token != null) {
      await _controller.runJavaScript('''
        try {
          localStorage.setItem('token', '$_token');
          localStorage.setItem('auth_token', '$_token');
        } catch (e) { console.log('token inject failed', e); }
      ''');
    }

    await _controller.loadRequest(
      Uri.parse('${widget.baseUrl}/#/school/lessons/${widget.lessonId}'),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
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
