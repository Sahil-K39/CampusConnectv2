import 'dart:convert';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../features/listings/presentation/listing_detail_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../navigation/app_navigator.dart';

const AndroidNotificationChannel _alertsChannel = AndroidNotificationChannel(
  'campusconnect_alerts',
  'CampusConnect Alerts',
  description: 'Booking, listing, and account updates from CampusConnect.',
  importance: Importance.high,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _deviceToken;
  String? _pendingListingId;
  bool _openNotificationsPending = false;

  bool get isInitialized => _initialized;
  Stream<String> get tokenRefreshStream => FirebaseMessaging.instance.onTokenRefresh;

  Future<void> initialize() async {
    if (_initialized) return;

    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _initializeLocalNotifications();
    await _requestPermissions();

    final token = await FirebaseMessaging.instance.getToken();
    _deviceToken = token;
    if (kDebugMode) {
      debugPrint('CampusConnect FCM token: $token');
    }

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteMessage);

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _queueNavigation(initialMessage.data);
    }

    _initialized = true;
  }

  Future<String?> getDeviceToken() async {
    if (!_initialized) return null;
    _deviceToken ??= await FirebaseMessaging.instance.getToken();
    return _deviceToken;
  }

  Future<void> _initializeLocalNotifications() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) {
          _queueNavigation(const <String, dynamic>{});
          return;
        }

        try {
          final data = jsonDecode(payload) as Map<String, dynamic>;
          _queueNavigation(data);
        } catch (_) {
          _queueNavigation(const <String, dynamic>{});
        }
      },
    );

    final androidLocal = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidLocal?.createNotificationChannel(_alertsChannel);
  }

  Future<void> _requestPermissions() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    final androidLocal = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidLocal?.requestNotificationsPermission();
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    await _localNotifications.show(
      notification.hashCode,
      notification.title ?? 'CampusConnect',
      notification.body ?? 'You have a new update.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _alertsChannel.id,
          _alertsChannel.name,
          channelDescription: _alertsChannel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _handleRemoteMessage(RemoteMessage message) {
    _queueNavigation(message.data);
  }

  void _queueNavigation(Map<String, dynamic> data) {
    final listingId = _extractListingId(data);
    if (listingId != null && listingId.isNotEmpty) {
      _pendingListingId = listingId;
      _openNotificationsPending = false;
    } else {
      _pendingListingId = null;
      _openNotificationsPending = true;
    }

    flushPendingNavigation();
  }

  String? _extractListingId(Map<String, dynamic> data) {
    final listingId = data['listingId'] ?? data['listing_id'] ?? data['id'];
    if (listingId is String && listingId.isNotEmpty) {
      return listingId;
    }
    return null;
  }

  void flushPendingNavigation() {
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;

    final listingId = _pendingListingId;
    if (listingId != null) {
      _pendingListingId = null;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ListingDetailScreen(listingId: listingId),
        ),
      );
      return;
    }

    if (_openNotificationsPending) {
      _openNotificationsPending = false;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const NotificationsScreen(),
        ),
      );
    }
  }
}
