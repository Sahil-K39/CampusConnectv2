import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/models/app_models.dart';
import '../core/network/api_client.dart';
import '../core/notifications/push_notification_service.dart';
import '../core/storage/session_storage.dart';
import '../data/campus_repository.dart';

class AppController extends ChangeNotifier {
  AppController._({
    required SessionStorage storage,
    required ApiClient apiClient,
    required CampusRepository repository,
    required AppUser? user,
  })  : _storage = storage,
        _apiClient = apiClient,
        _repository = repository,
        _user = user;

  final SessionStorage _storage;
  final ApiClient _apiClient;
  final CampusRepository _repository;

  AppUser? _user;
  bool _initialized = false;
  bool _authBusy = false;
  Set<String> _savedIds = <String>{};
  StreamSubscription<String>? _pushTokenRefreshSubscription;

  static Future<AppController> create({
    SessionStorage? storage,
    ApiClient? apiClient,
    CampusRepository? repository,
    AppUser? user,
    bool bootstrap = true,
  }) async {
    final resolvedStorage = storage ?? await SessionStorage.create();
    final snapshot = resolvedStorage.read();
    final resolvedApiClient = apiClient ??
        ApiClient(
          storage: resolvedStorage,
          accessToken: snapshot.accessToken,
          refreshCookie: snapshot.refreshCookie,
          baseUrl: snapshot.apiBaseUrl,
        );
    if (repository == null) {
      await resolvedApiClient.ensureReachableBaseUrl(
        preferredBaseUrl: snapshot.apiBaseUrl,
      );
    }
    final resolvedRepository = repository ?? CampusRepository(resolvedApiClient);
    final controller = AppController._(
      storage: resolvedStorage,
      apiClient: resolvedApiClient,
      repository: resolvedRepository,
      user: user ?? snapshot.user,
    );
    if (bootstrap) {
      await controller.bootstrap();
    } else {
      controller._initialized = true;
    }
    controller._bindPushTokenRefresh();
    return controller;
  }

  CampusRepository get repository => _repository;
  AppUser? get user => _user;
  bool get initialized => _initialized;
  bool get authBusy => _authBusy;
  bool get isSignedIn => _user != null;
  bool get isOwner => _user?.role == 'employee';
  bool get isAdmin => _user?.role == 'admin';
  Set<String> get savedIds => _savedIds;
  String get apiBaseUrl => _apiClient.baseUrl;

  bool isSaved(String listingId) => _savedIds.contains(listingId);

  Future<void> bootstrap() async {
    if (_initialized) return;

    try {
      if (_apiClient.hasSession) {
        _user = await _repository.me();
        await _storage.writeUser(_user);
        await refreshSaved();
        await _registerPushToken();
      }
    } on AuthenticationRequiredException {
      await clearSession();
    } catch (_) {
      // Keep public browsing available even if the backend/auth bootstrap fails.
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _authBusy = true;
    notifyListeners();

    try {
      final result = await _repository.login(email: email, password: password);
      _user = result.user;
      await _storage.writeUser(_user);
      await refreshSaved();
      await _registerPushToken();
    } finally {
      _authBusy = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _authBusy = true;
    notifyListeners();

    try {
      final result = await _repository.register(
        name: name,
        email: email,
        password: password,
      );
      _user = result.user;
      _savedIds = <String>{};
      await _storage.writeUser(_user);
      await _registerPushToken();
    } finally {
      _authBusy = false;
      notifyListeners();
    }
  }

  Future<void> loginWithGoogle(String accessToken) async {
    _authBusy = true;
    notifyListeners();

    try {
      final result = await _repository.loginWithGoogle(accessToken);
      _user = result.user;
      await _storage.writeUser(_user);
      await refreshSaved();
      await _registerPushToken();
    } finally {
      _authBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _authBusy = true;
    notifyListeners();
    try {
      await _unregisterPushToken();
      await _repository.logout();
    } catch (_) {
      // Clear local state even if the network logout fails.
    } finally {
      await clearSession();
      _authBusy = false;
      notifyListeners();
    }
  }

  Future<void> clearSession() async {
    _user = null;
    _savedIds = <String>{};
    await _apiClient.clearSession();
    await _storage.clear();
  }

  Future<void> refreshSaved() async {
    if (!isSignedIn) {
      _savedIds = <String>{};
      notifyListeners();
      return;
    }

    try {
      final listings = await _repository.fetchSavedListings();
      _savedIds = listings.map((listing) => listing.id).toSet();
      notifyListeners();
    } on AuthenticationRequiredException {
      await clearSession();
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> toggleSaved(String listingId) async {
    if (!isSignedIn) {
      throw AuthenticationRequiredException('Please sign in to save listings.');
    }

    final saved = await _repository.toggleSaved(listingId);
    if (saved) {
      _savedIds = {..._savedIds, listingId};
    } else {
      _savedIds = _savedIds.where((id) => id != listingId).toSet();
    }
    notifyListeners();
    return saved;
  }

  Future<void> refreshUser() async {
    if (!isSignedIn) return;
    _user = await _repository.me();
    await _storage.writeUser(_user);
    await _registerPushToken();
    notifyListeners();
  }

  Future<void> promoteToOwner() async {
    _user = await _repository.setOwnerRole();
    await _storage.writeUser(_user);
    notifyListeners();
  }

  Future<String> redetectApiBaseUrl() async {
    final resolved = await _apiClient.redetectBaseUrl();
    notifyListeners();
    return resolved;
  }

  Future<String> useCustomApiBaseUrl(String baseUrl) async {
    final resolved = await _apiClient.useCustomBaseUrl(baseUrl);
    notifyListeners();
    return resolved;
  }

  void _bindPushTokenRefresh() {
    _pushTokenRefreshSubscription?.cancel();
    if (!PushNotificationService.instance.isInitialized) {
      _pushTokenRefreshSubscription = null;
      return;
    }

    _pushTokenRefreshSubscription = PushNotificationService.instance.tokenRefreshStream.listen(
      (token) {
        if (_user == null || token.isEmpty) return;
        unawaited(_repository.registerDeviceToken(token: token, platform: 'android'));
      },
      onError: (_) {
        // Keep token refresh failures silent so auth state stays stable.
      },
    );
  }

  Future<void> _registerPushToken() async {
    if (!isSignedIn) return;

    try {
      final token = await PushNotificationService.instance.getDeviceToken();
      if (token == null || token.isEmpty) return;
      await _repository.registerDeviceToken(token: token, platform: 'android');
    } catch (_) {
      // Push registration should not block auth or app bootstrap.
    }
  }

  Future<void> _unregisterPushToken() async {
    if (!isSignedIn) return;

    try {
      final token = await PushNotificationService.instance.getDeviceToken();
      if (token == null || token.isEmpty) return;
      await _repository.unregisterDeviceToken(token);
    } catch (_) {
      // Keep logout resilient even if the push token call fails.
    }
  }

  @override
  void dispose() {
    _pushTokenRefreshSubscription?.cancel();
    super.dispose();
  }
}
