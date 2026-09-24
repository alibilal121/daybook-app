import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<void> _registerWebServiceWorker(String path) async {
  try {
    await web.window.navigator.serviceWorker.register(path.toJS).toDart;
  } catch (e) {
    // Swallow — SW may already be registered
  }
}

// Public wrapper (avoids exposing html outside web builds)
Future<void> registerServiceWorker(String path) =>
    _registerWebServiceWorker(path);
