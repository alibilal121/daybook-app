import 'package:daybook_app/core/config/app_config.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../api/api_client.dart';

/// Wraps Google + Apple sign-in for both mobile and web.
/// Server-side verification lives at /api/auth/google and /api/auth/apple.
class SocialAuthService {
  SocialAuthService(this._api);
  final ApiClient _api;

  // google_sign_in 7.x replaced the old per-call `GoogleSignIn(...)`
  // constructor + `.signIn()` with a process-wide singleton that must be
  // `initialize()`d exactly once before `.authenticate()` is ever called.
  bool _googleInitialized = false;

  // ── Google ───────────────────────────────────────
  /// Sign in with Google. Returns the ID token from Google.
  Future<String> getGoogleIdToken() async {
    // 1. Fetch the Web Client ID from our backend — required as serverClientId
    final cfg = await _api.get('/auth/google/client-id');
    final clientId = cfg.data?['clientId'] as String?;
    if (clientId == null || clientId.isEmpty) {
      throw Exception('Google sign-in not configured');
    }

    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize(serverClientId: clientId);
      _googleInitialized = true;
    }

    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Google did not return an ID token');
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw Exception('Sign-in cancelled');
      }
      rethrow;
    }
  }

  // ── Apple ────────────────────────────────────────
  /// Sign in with Apple. Returns (identityToken, firstName, lastName).
  Future<AppleSignInPayload> getAppleIdentityToken() async {
    final cfg = await _api.get('/auth/apple/client-id');
    final serviceId = cfg.data?['clientId'] as String?;
    final redirectUri = cfg.data?['redirectUri'] as String?;
    if (serviceId == null || serviceId.isEmpty) {
      throw Exception('Apple sign-in not configured');
    }

    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName
      ],
      webAuthenticationOptions: kIsWeb || Platform.isAndroid
          ? WebAuthenticationOptions(
              clientId: serviceId,
              redirectUri: Uri.parse(redirectUri ??
                  '${AppConfig.apiOrigin}/api/auth/apple/callback'),
            )
          : null,
    );

    final token = credential.identityToken;
    if (token == null || token.isEmpty) {
      throw Exception('Apple did not return an identity token');
    }
    return AppleSignInPayload(
      identityToken: token,
      firstName: credential.givenName,
      lastName: credential.familyName,
    );
  }
}

class AppleSignInPayload {
  AppleSignInPayload({
    required this.identityToken,
    this.firstName,
    this.lastName,
  });
  final String identityToken;
  final String? firstName;
  final String? lastName;
}
