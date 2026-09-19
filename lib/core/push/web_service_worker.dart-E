import 'dart:html' as html;

Future<void> _registerWebServiceWorker(String path) async {
  try {
    await html.window.navigator.serviceWorker?.register(path);
  } catch (e) {
    // Swallow — SW may already be registered
  }
}

// Public wrapper (avoids exposing html outside web builds)
Future<void> registerServiceWorker(String path) =>
    _registerWebServiceWorker(path);
