import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/config/app_config.dart';

enum SocialProvider {
  google('GOOGLE'),
  apple('APPLE');

  const SocialProvider(this.apiValue);

  final String apiValue;
}

/// Provider ID token plus the profile name (Apple only shares it on first sign-in).
class SocialCredential {
  const SocialCredential({
    required this.provider,
    required this.idToken,
    this.firstName,
    this.lastName,
  });

  final SocialProvider provider;
  final String idToken;
  final String? firstName;
  final String? lastName;
}

class SocialSignInException implements Exception {
  const SocialSignInException(this.message);

  final String message;

  @override
  String toString() => message;
}

final socialSignInServiceProvider = Provider<SocialSignInService>(
  (ref) => SocialSignInService(),
);

/// Runs the native Google / Apple sign-in sheets and returns an ID token for
/// the backend. Returns null when the user cancels.
class SocialSignInService {
  Future<void>? _googleInit;

  /// Sign in with Apple is offered on Apple platforms only.
  static bool get isAppleAvailable =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<SocialCredential?> signIn(SocialProvider provider) {
    return switch (provider) {
      SocialProvider.google => _signInWithGoogle(),
      SocialProvider.apple => _signInWithApple(),
    };
  }

  Future<void> signOut() async {
    if (_googleInit == null) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Signing out of Google is best-effort; the Pantri session is already cleared.
    }
  }

  Future<void> _ensureGoogleInitialized() {
    return _googleInit ??= GoogleSignIn.instance.initialize(
      clientId: defaultTargetPlatform == TargetPlatform.iOS &&
              AppConfig.googleIosClientId.isNotEmpty
          ? AppConfig.googleIosClientId
          : null,
      serverClientId: AppConfig.googleServerClientId.isEmpty
          ? null
          : AppConfig.googleServerClientId,
    );
  }

  Future<SocialCredential?> _signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const SocialSignInException(
          'Google did not return a sign-in token. Please try again.',
        );
      }
      final names = (account.displayName ?? '').trim().split(RegExp(r'\s+'));
      return SocialCredential(
        provider: SocialProvider.google,
        idToken: idToken,
        firstName: names.isNotEmpty && names.first.isNotEmpty
            ? names.first
            : null,
        lastName: names.length > 1 ? names.sublist(1).join(' ') : null,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      _googleInit = null;
      throw SocialSignInException(
        e.description?.isNotEmpty == true
            ? 'Google sign-in failed: ${e.description}'
            : 'Google sign-in failed. Please try again.',
      );
    }
  }

  Future<SocialCredential?> _signInWithApple() async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final idToken = credential.identityToken;
      if (idToken == null || idToken.isEmpty) {
        throw const SocialSignInException(
          'Apple did not return a sign-in token. Please try again.',
        );
      }
      return SocialCredential(
        provider: SocialProvider.apple,
        idToken: idToken,
        firstName: credential.givenName,
        lastName: credential.familyName,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      throw const SocialSignInException(
        'Sign in with Apple failed. Please try again.',
      );
    } on SignInWithAppleException {
      throw const SocialSignInException(
        'Sign in with Apple is not available on this device.',
      );
    }
  }
}
