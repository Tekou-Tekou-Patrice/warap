import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';

import 'package:http/http.dart' as http;

import 'api.dart';

class Analytics {
  Analytics({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Random _random = Random.secure();
  final Map<String, Future<void>> _pendingEvents = {};

  String newSessionId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
      '${_random.nextInt(1 << 32).toRadixString(36)}';

  void track(
    String userId,
    String eventName, {
    String? feature,
    String? sessionId,
  }) {
    final queueKey = sessionId ?? userId;
    final pending = (_pendingEvents[queueKey] ?? Future<void>.value()).then(
      (_) => _send(userId, eventName, feature: feature, sessionId: sessionId),
    );
    _pendingEvents[queueKey] = pending;
    unawaited(
      pending.whenComplete(() {
        if (identical(_pendingEvents[queueKey], pending)) {
          _pendingEvents.remove(queueKey);
        }
      }),
    );
  }

  Future<void> _send(
    String userId,
    String eventName, {
    String? feature,
    String? sessionId,
  }) async {
    try {
      final body = <String, String>{'userId': userId, 'eventName': eventName};
      if (feature != null) body['feature'] = feature;
      if (sessionId != null) body['sessionId'] = sessionId;
      final response = await _client
          .post(
            api.uri('/api/analytics/events'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        developer.log(
          'Analytics event was not accepted (${response.statusCode})',
          name: 'kwatajob.analytics',
        );
      }
    } catch (error, stackTrace) {
      developer.log(
        'Analytics event could not be sent',
        name: 'kwatajob.analytics',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

final analytics = Analytics();
