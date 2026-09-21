import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/token_bridge.dart';

/// Mounts the React + Phaser adventure game inside a native WebView.
///
/// Auth flow:
///   1. Reads the JWT from local storage
///   2. Before the page loads, injects it into localStorage as `token`
///   3. The React app's auth context picks it up and the user is already logged in
///
/// Navigation flow:
///   1. JS → Flutter bridge via 'AdventureBridge.postMessage'
///   2. Messages of shape { action: 'exit' | 'inventory' | 'quests' | 'passport', payload }
///   3. Flutter routes to native screens or pops back
class AdventureWebViewScreen extends StatefulWidget {
  const AdventureWebViewScreen({
    super.key,
    this.initialPath = '/adventure',
    this.baseUrl = 'https://realtime.erydu.com/app',
  });

  final String initialPath;
  final String baseUrl;

  @override
  State<AdventureWebViewScreen> createState() => _AdventureWebViewScreenState();
}

class _AdventureWebViewScreenState extends State<AdventureWebViewScreen> {
  late final WebViewController _controller;
  bool _ready = false;
  String? _token;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _token = await TokenBridge.read();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFE8D8B8))
      ..addJavaScriptChannel(
        'AdventureBridge',
        onMessageReceived: _onBridgeMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (p == 100 && !_ready) setState(() => _ready = true);
          },
          onWebResourceError: (e) {
            debugPrint('[adventure] webview error: ${e.description}');
          },
          onNavigationRequest: (req) {
            // Keep everything inside the same domain
            if (req.url.startsWith(widget.baseUrl)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      );

    // Inject token into localStorage before the React app boots
    if (_token != null) {
      await _controller.runJavaScript('''
        try {
          localStorage.setItem('token', '$_token');
          localStorage.setItem('auth_token', '$_token');
        } catch (e) { console.log('token inject failed', e); }
      ''');
    }

    await _controller.loadRequest(
      Uri.parse('${widget.baseUrl}/#${widget.initialPath}'),
    );
  }

  void _onBridgeMessage(JavaScriptMessage msg) {
    debugPrint('[adventure] bridge: ${msg.message}');
    // Message format expected: {"action": "...", "payload": {...}}
    // You can parse and handle here — for now we just log.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8D8B8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        title: const Text('🧭 Adventure'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            tooltip: 'Reload',
            onPressed: () => _controller.reload(),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            icon: const Icon(LucideIcons.moreVertical),
            onSelected: (route) => Navigator.pushNamed(context, route),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: '/adventure/avatar',
                child: Row(
                  children: [
                    Icon(LucideIcons.palette, size: 18),
                    SizedBox(width: 12),
                    Text('Customize'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: '/adventure/inventory',
                child: Row(
                  children: [
                    Icon(LucideIcons.package, size: 18),
                    SizedBox(width: 12),
                    Text('Inventory'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: '/adventure/quests',
                child: Row(
                  children: [
                    Icon(LucideIcons.listChecks, size: 18),
                    SizedBox(width: 12),
                    Text('Quests'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (!_ready)
            const ColoredBox(
              color: Color(0xFFE8D8B8),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm),
                    SizedBox(height: 16),
                    Text('Loading world…',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
