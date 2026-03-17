import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_models.dart';

class SessionSnapshot {
  const SessionSnapshot({
    required this.accessToken,
    required this.refreshCookie,
    required this.user,
    required this.apiBaseUrl,
  });

  final String? accessToken;
  final String? refreshCookie;
  final AppUser? user;
  final String? apiBaseUrl;
}

class SessionStorage {
  SessionStorage(this._prefs);

  static const _accessTokenKey = 'cc_mobile_access_token';
  static const _refreshCookieKey = 'cc_mobile_refresh_cookie';
  static const _userKey = 'cc_mobile_user';
  static const _apiBaseUrlKey = 'cc_mobile_api_base_url';

  final SharedPreferences _prefs;

  static Future<SessionStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SessionStorage(prefs);
  }

  SessionSnapshot read() {
    return SessionSnapshot(
      accessToken: _prefs.getString(_accessTokenKey),
      refreshCookie: _prefs.getString(_refreshCookieKey),
      user: AppUser.decode(_prefs.getString(_userKey)),
      apiBaseUrl: _prefs.getString(_apiBaseUrlKey),
    );
  }

  Future<void> writeTokens({
    required String? accessToken,
    required String? refreshCookie,
  }) async {
    if (accessToken == null || accessToken.isEmpty) {
      await _prefs.remove(_accessTokenKey);
    } else {
      await _prefs.setString(_accessTokenKey, accessToken);
    }

    if (refreshCookie == null || refreshCookie.isEmpty) {
      await _prefs.remove(_refreshCookieKey);
    } else {
      await _prefs.setString(_refreshCookieKey, refreshCookie);
    }
  }

  Future<void> writeUser(AppUser? user) async {
    if (user == null) {
      await _prefs.remove(_userKey);
      return;
    }

    await _prefs.setString(_userKey, user.encode());
  }

  Future<void> writeApiBaseUrl(String? apiBaseUrl) async {
    if (apiBaseUrl == null || apiBaseUrl.isEmpty) {
      await _prefs.remove(_apiBaseUrlKey);
      return;
    }

    await _prefs.setString(_apiBaseUrlKey, apiBaseUrl);
  }

  Future<void> clear() async {
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshCookieKey);
    await _prefs.remove(_userKey);
  }
}
