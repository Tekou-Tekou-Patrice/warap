import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../services/api.dart';
import '../services/notification_navigation.dart';
import '../theme/app_theme.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final List<Map<String, dynamic>> _notifications = [];
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _socketSubscription;
  Timer? _reconnectTimer;
  String? _userId;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _socketSubscription?.cancel();
    _channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifications')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          )
        : _notifications.isEmpty
        ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.notifications_none, size: 52, color: Colors.grey),
                SizedBox(height: 10),
                Text('Vous n’avez pas encore de notification.'),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: _notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (context, index) =>
                  _notificationTile(_notifications[index]),
            ),
          ),
  );

  Widget _notificationTile(Map<String, dynamic> notification) {
    final read = notification['lue'] == true;
    final type = notification['type']?.toString() ?? '';
    return Card(
      elevation: 0,
      color: read ? null : green.withValues(alpha: .08),
      child: ListTile(
        onTap: () => _openNotification(notification),
        leading: CircleAvatar(
          backgroundColor: read ? Colors.grey.shade200 : paleYellow,
          child: Icon(_iconFor(type), color: read ? Colors.grey : orange),
        ),
        title: Text(
          notification['titre']?.toString() ?? 'WARAP',
          style: TextStyle(
            fontWeight: read ? FontWeight.normal : FontWeight.bold,
          ),
        ),
        subtitle: Text(
          notification['message']?.toString() ?? '',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!read) const Icon(Icons.circle, color: red, size: 10),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  Future<void> _openNotification(Map<String, dynamic> notification) async {
    if (notification['lue'] != true) await _markRead(notification);
    if (!mounted) return;
    final userId = _userId;
    if (userId == null) return;
    final rawData = notification['data'];
    final data = rawData is Map<String, dynamic>
        ? rawData
        : <String, dynamic>{};
    await NotificationNavigation.open(
      context: context,
      userId: userId,
      type: notification['type']?.toString() ?? '',
      data: data,
      title: notification['titre']?.toString() ?? 'Notification',
      message: notification['message']?.toString() ?? '',
    );
  }

  IconData _iconFor(String type) => switch (type) {
    'MESSAGE' => Icons.chat_bubble_outline,
    'CANDIDATURE' || 'CANDIDATURE_STATUS' => Icons.work_outline,
    'AMBASSADOR_INVITATION' || 'AMBASSADOR_RESPONSE' => Icons.campaign_outlined,
    'AMBASSADOR_COMMISSION' => Icons.payments_outlined,
    'EVENT_REGISTRATION' => Icons.event_available_outlined,
    _ => Icons.notifications_outlined,
  };

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    _userId = preferences.getString('user_id');
    final userId = _userId;
    if (userId == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Connectez-vous pour voir vos notifications.';
        });
      }
      return;
    }
    try {
      final response = await api.get('/api/notifications/utilisateur/$userId');
      if (response is! List) {
        throw const FormatException('Liste de notifications invalide.');
      }
      if (!mounted) return;
      setState(() {
        _notifications
          ..clear()
          ..addAll(response.whereType<Map<String, dynamic>>());
        _loading = false;
        _error = null;
      });
      _connectSocket(userId);
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _refresh() async {
    final userId = _userId;
    if (userId == null) return _load();
    try {
      final response = await api.get('/api/notifications/utilisateur/$userId');
      if (response is! List) {
        throw const FormatException('Liste de notifications invalide.');
      }
      if (mounted) {
        setState(() {
          _notifications
            ..clear()
            ..addAll(response.whereType<Map<String, dynamic>>());
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  Future<void> _connectSocket(String userId) async {
    if (!mounted) return;
    try {
      final socket = WebSocketChannel.connect(
        api.webSocketUri(
          '/ws/notifications?userId=${Uri.encodeQueryComponent(userId)}',
        ),
      );
      await socket.ready;
      if (!mounted) {
        await socket.sink.close();
        return;
      }
      _channel = socket;
      _socketSubscription = socket.stream.listen(
        _receive,
        onError: (Object error, StackTrace stackTrace) {
          _scheduleReconnect();
        },
        onDone: _scheduleReconnect,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (!mounted || _userId == null || _reconnectTimer?.isActive == true) {
      return;
    }
    _reconnectTimer = Timer(
      const Duration(seconds: 4),
      () => _connectSocket(_userId!),
    );
  }

  void _receive(dynamic raw) {
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is! Map<String, dynamic> || decoded['id'] == null) return;
      if (_notifications.any(
        (item) => item['id']?.toString() == decoded['id'].toString(),
      )) {
        return;
      }
      if (mounted) setState(() => _notifications.insert(0, decoded));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Une notification temps réel n’a pas pu être lue : $error',
            ),
          ),
        );
      }
    }
  }

  Future<void> _markRead(Map<String, dynamic> notification) async {
    final userId = _userId;
    final notificationId = notification['id']?.toString();
    if (userId == null || notificationId == null) return;
    try {
      final response = await api.put(
        '/api/notifications/utilisateur/$userId/$notificationId/lue',
        {},
      );
      if (response is Map<String, dynamic> && mounted) {
        final index = _notifications.indexWhere(
          (item) => item['id'].toString() == notificationId,
        );
        if (index >= 0) {
          setState(() => _notifications[index] = response);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }
}
