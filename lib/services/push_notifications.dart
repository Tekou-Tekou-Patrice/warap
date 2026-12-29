import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_navigator.dart';
import '../pages/notifications_page.dart';
import 'api.dart';
import 'notification_navigation.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

class PushNotifications {
  PushNotifications._();

  static final PushNotifications instance = PushNotifications._();
  static const _tokenPreference = 'fcm_registered_token';
  static const _channel = AndroidNotificationChannel(
    'kwatajob_notifications',
    'Notifications WARAP',
    description: 'Messages, candidatures et activité de vos entreprises.',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized ||
        kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _local.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    _messageSubscription = FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _openNotifications,
    );
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) _openNotifications(initialMessage);
    _tokenSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
      _refreshToken,
      onError: (Object error, StackTrace stackTrace) {
        developer.log(
          'FCM token refresh failed',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
    _initialized = true;
  }

  Future<void> registerAfterLogin(String userId, String password) async {
    if (kIsWeb || !_initialized) return;
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) return;

    final preferences = await SharedPreferences.getInstance();
    final oldToken = preferences.getString(_tokenPreference);
    if (oldToken != null && oldToken.isNotEmpty && oldToken != token) {
      try {
        await api.put('/api/notifications/utilisateur/$userId/appareil', {
          'ancienToken': oldToken,
          'nouveauToken': token,
          'platform': defaultTargetPlatform.name,
        });
        await preferences.setString(_tokenPreference, token);
        return;
      } catch (error, stackTrace) {
        developer.log(
          'Could not rotate the registered push token; retrying registration',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    await api.post('/api/notifications/utilisateur/$userId/appareil', {
      'token': token,
      'platform': defaultTargetPlatform.name,
    }, walletPassword: password);
    await preferences.setString(_tokenPreference, token);
  }

  Future<void> _refreshToken(String newToken) async {
    if (kIsWeb || newToken.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final oldToken = preferences.getString(_tokenPreference);
    final userId = preferences.getString('user_id');
    if (oldToken == null || oldToken.isEmpty || userId == null) return;
    try {
      await api.put('/api/notifications/utilisateur/$userId/appareil', {
        'ancienToken': oldToken,
        'nouveauToken': newToken,
        'platform': defaultTargetPlatform.name,
      });
      await preferences.setString(_tokenPreference, newToken);
    } catch (error, stackTrace) {
      developer.log(
        'Could not update the device push token',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _local.show(
      id: notification.hashCode,
      title: notification.title ?? 'WARAP',
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'kwatajob_notifications',
          'Notifications WARAP',
          channelDescription:
              'Messages, candidatures et activité de vos entreprises.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode({
        ...message.data,
        'notificationTitle': notification.title ?? 'WARAP',
        'notificationBody': notification.body ?? '',
      }),
    );
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) {
      _openNotificationsPage();
      return;
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) {
        _openNotificationsPage();
        return;
      }
      unawaited(
        _openNotificationData(
          decoded,
          title: decoded['notificationTitle']?.toString() ?? 'WARAP',
          message: decoded['notificationBody']?.toString() ?? '',
        ),
      );
    } on FormatException catch (error, stackTrace) {
      developer.log(
        'Local notification payload could not be read',
        error: error,
        stackTrace: stackTrace,
      );
      _openNotificationsPage();
    }
  }

  void _openNotifications(RemoteMessage message) {
    unawaited(
      _openNotificationData(
        message.data,
        title: message.notification?.title ?? 'WARAP',
        message: message.notification?.body ?? '',
      ),
    );
  }

  Future<void> _openNotificationData(
    Map<String, dynamic> data, {
    required String title,
    required String message,
  }) async {
    final context = navigatorKey.currentContext;
    if (context == null) {
      developer.log(
        'Notification was tapped before the app navigator was ready',
        name: 'kwatajob.notifications',
      );
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('user_id');
    if (userId == null) {
      _openNotificationsPage();
      return;
    }

    final notificationId = data['notificationId']?.toString();
    if (notificationId != null && notificationId.isNotEmpty) {
      try {
        await api.put(
          '/api/notifications/utilisateur/$userId/$notificationId/lue',
          {},
        );
      } catch (error, stackTrace) {
        developer.log(
          'Could not mark the tapped notification as read',
          name: 'kwatajob.notifications',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    if (!context.mounted) return;
    await NotificationNavigation.open(
      context: context,
      userId: userId,
      type: data['type']?.toString() ?? '',
      data: data,
      title: title,
      message: message,
    );
  }

  void _openNotificationsPage() {
    navigatorKey.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsPage()),
    );
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();
    await _openedSubscription?.cancel();
    _initialized = false;
  }
}
