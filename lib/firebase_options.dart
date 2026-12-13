import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

/// Optional per-build public client configuration. Never include service-account
/// credentials or private keys here. Values must belong to the operator's own
/// development project, not the original hosted service.
class DefaultFirebaseOptions {
  static const enabled = bool.fromEnvironment('ERYDU_ENABLE_FIREBASE');
  static const apiKey = String.fromEnvironment('ERYDU_FIREBASE_API_KEY');
  static const appId = String.fromEnvironment('ERYDU_FIREBASE_APP_ID');
  static const senderId = String.fromEnvironment('ERYDU_FIREBASE_SENDER_ID');
  static const projectId = String.fromEnvironment('ERYDU_FIREBASE_PROJECT_ID');
  static const vapidKey = String.fromEnvironment('ERYDU_FIREBASE_VAPID_KEY');
  static const bool webWorkerConfigured =
      bool.fromEnvironment('ERYDU_FIREBASE_WEB_WORKER_CONFIGURED');

  static bool get configured =>
      enabled &&
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      senderId.isNotEmpty &&
      projectId.isNotEmpty;

  static FirebaseOptions get currentPlatform {
    if (!configured) throw StateError('Firebase is not configured');
    return const FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: senderId,
      projectId: projectId,
    );
  }
}
