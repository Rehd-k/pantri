import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/dio_client.dart';

const _androidChannel = AndroidNotificationChannel(
  'pantri_default',
  'Orders & account',
  description: 'Order updates, verification and account notifications',
  importance: Importance.high,
);

/// Runs in a background isolate for data messages while the app is not in
/// the foreground. Notification messages are displayed by the OS itself.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

final pushServiceProvider = Provider<PushService>((ref) {
  final service = PushService(ref.watch(dioProvider));
  ref.onDispose(service.dispose);
  return service;
});

/// Firebase Cloud Messaging integration: permission, device registration with
/// the Pantri API, foreground display, and tap handling.
class PushService {
  PushService(this._dio);

  final Dio _dio;
  final _local = FlutterLocalNotificationsPlugin();
  final _openedLinks = StreamController<Uri>.broadcast();
  final _received = StreamController<RemoteMessage>.broadcast();
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  String? _registeredToken;
  bool _listening = false;

  static bool _firebaseReady = false;

  /// Whether Firebase initialised (needs google-services.json /
  /// GoogleService-Info.plist in the native projects).
  static bool get isAvailable => _firebaseReady;

  /// Call once from `main()` before `runApp`.
  static Future<void> initializeFirebase() async {
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);
      _firebaseReady = true;
    } catch (e) {
      debugPrint('Push disabled: Firebase is not configured ($e)');
    }
  }

  /// Deep links from tapped notifications (cold start, background and foreground).
  Stream<Uri> get openedLinks => _openedLinks.stream;

  /// Messages that arrived while the app was open (used to refresh the inbox).
  Stream<RemoteMessage> get received => _received.stream;

  /// Sets up listeners; safe to call more than once.
  Future<void> startListening() async {
    if (!_firebaseReady || _listening) return;
    _listening = true;

    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _emitLink(_linkFromPayload(response.payload)),
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_androidChannel);

    final messaging = FirebaseMessaging.instance;
    // iOS shows the banner itself; Android needs a local notification.
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    _foregroundSub = FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _emitLink(message.data['link'] as String?),
    );

    final initial = await messaging.getInitialMessage();
    if (initial != null) _emitLink(initial.data['link'] as String?);

    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _emitLink(_linkFromPayload(launch!.notificationResponse?.payload));
    }
  }

  /// Asks for permission and registers this device for the signed-in user.
  Future<void> register() async {
    if (!_firebaseReady) return;
    await startListening();
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // The FCM token is only available once APNs has issued its token.
        for (var i = 0; i < 10; i++) {
          if (await messaging.getAPNSToken() != null) break;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }

      // The backend sends via firebase-admin, which targets FCM registration
      // tokens; register()/onRegistered yield installation IDs instead.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await _sendToken(token);

      // ignore: deprecated_member_use
      _tokenRefreshSub ??= messaging.onTokenRefresh.listen(_sendToken);
    } catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }

  /// Detaches this device from the account (call before clearing the session).
  Future<void> unregister() async {
    final token = _registeredToken;
    _registeredToken = null;
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    if (!_firebaseReady) return;
    try {
      if (token != null) {
        await _dio.delete<void>('/devices/${Uri.encodeComponent(token)}');
      }
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('Push unregister failed: $e');
    }
  }

  Future<void> _sendToken(String token) async {
    await _dio.post<void>(
      '/devices',
      data: {
        'token': token,
        'platform': defaultTargetPlatform == TargetPlatform.iOS
            ? 'IOS'
            : 'ANDROID',
      },
    );
    _registeredToken = token;
  }

  void _onForegroundMessage(RemoteMessage message) {
    _received.add(message);
    final notification = message.notification;
    if (notification == null) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;

    _local.show(
      id: message.messageId?.hashCode ?? notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@drawable/ic_notification',
        ),
      ),
      payload: jsonEncode({'link': message.data['link']}),
    );
  }

  String? _linkFromPayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      return decoded is Map ? decoded['link'] as String? : null;
    } catch (_) {
      return null;
    }
  }

  void _emitLink(String? link) {
    if (link == null || link.isEmpty) return;
    final uri = Uri.tryParse(link);
    if (uri != null) _openedLinks.add(uri);
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _foregroundSub?.cancel();
    _openedSub?.cancel();
    _openedLinks.close();
    _received.close();
  }
}
