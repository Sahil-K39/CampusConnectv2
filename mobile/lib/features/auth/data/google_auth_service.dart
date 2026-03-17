import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/app_config.dart';

class GoogleAuthService {
  GoogleAuthService._();

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: AppConfig.googleServerClientId.isEmpty
        ? (AppConfig.googleClientId.isEmpty ? null : AppConfig.googleClientId)
        : AppConfig.googleServerClientId,
    scopes: const <String>['openid', 'email', 'profile'],
  );

  static bool get isConfigured =>
      AppConfig.googleServerClientId.isNotEmpty || AppConfig.googleClientId.isNotEmpty;

  static Future<String> signInForAccessToken() async {
    if (!isConfigured) {
      throw Exception(
        'Google sign-in is not configured for mobile yet. Add GOOGLE_SERVER_CLIENT_ID as a Dart define.',
      );
    }

    final account = await _googleSignIn.signIn();
    if (account == null) {
      throw Exception('Google sign-in was cancelled.');
    }

    final authentication = await account.authentication;
    final accessToken = authentication.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Google did not return an access token.');
    }
    return accessToken;
  }
}
