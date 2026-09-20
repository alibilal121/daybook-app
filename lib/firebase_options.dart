// File generated manually from Firebase Console config.
// flutterfire configure couldn't run (needs interactive auth),
// so we hand-wrote the web config. If you later run
// `flutterfire configure`, this file will be regenerated.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      default:
        return web;
    }
  }

  // ═══════════════════════════════════════════════════════
  // Web (used for Chrome + web deployments)
  // ═══════════════════════════════════════════════════════
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA-AVys17vC2pbyctiuxp-EQKU032T4lhI',
    authDomain: 'daybook-erydu.firebaseapp.com',
    projectId: 'daybook-erydu',
    storageBucket: 'daybook-erydu.firebasestorage.app',
    messagingSenderId: '121858009108',
    appId: '1:121858009108:web:6d10e244559465b2a91f01',
  );

  // ═══════════════════════════════════════════════════════
  // Android — fill in when you build the native app
  // (Get these values from Firebase Console → Add Android app)
  // ═══════════════════════════════════════════════════════
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_WHEN_ANDROID',
    appId: 'REPLACE_WHEN_ANDROID',
    messagingSenderId: '121858009108',
    projectId: 'daybook-erydu',
    storageBucket: 'daybook-erydu.firebasestorage.app',
  );

  // ═══════════════════════════════════════════════════════
  // iOS — configured from GoogleService-Info.plist
  // ═══════════════════════════════════════════════════════
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AlzaSyB7X_-Cet46deZ8QsL1T7M7BGnlHjp4hj4',
    appId: '1:121858009108:ios:95f1b2e96f491caea91f01',
    messagingSenderId: '121858009108',
    projectId: 'daybook-erydu',
    storageBucket: 'daybook-erydu.firebasestorage.app',
    iosBundleId: 'com.erydu.daybook',
  );

  // ═══════════════════════════════════════════════════════
  // macOS
  // ═══════════════════════════════════════════════════════
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AlzaSyB7X_-Cet46deZ8QsL1T7M7BGnlHjp4hj4',
    appId: '1:121858009108:ios:95f1b2e96f491caea91f01',
    messagingSenderId: '121858009108',
    projectId: 'daybook-erydu',
    storageBucket: 'daybook-erydu.firebasestorage.app',
    iosBundleId: 'com.erydu.daybook',
  );
}