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

  // ── Google ───────────────────────────────────────
  /// Sign in with Google. Returns the ID token from Google.
  Future<String> getGoogleIdToken() async {
    // 1. Fetch the Web Client ID from our backend — required as serverClientId
    final cfg = await _api.get('/auth/google/client-id');
    final clientId = cfg.data?['clientId'] as String?;
    if (clientId == null || clientId.isEmpty) {
      throw Exception('Google sign-in not configured');
    }

    final googleSignIn = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: clientId,
    );

    final account = await googleSignIn.signIn();
    if (account == null) throw Exception('Sign-in cancelled');

    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Google did not return an ID token');
    }
    return idToken;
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
                  'https://realtime.erydu.com/api/auth/apple/callback'),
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
