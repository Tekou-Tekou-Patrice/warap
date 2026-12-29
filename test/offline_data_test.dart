import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kwatajob/services/api.dart';
import 'package:kwatajob/services/connection_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('serves the last saved response when internet is unavailable', () async {
    var offline = false;
    final client = MockClient((request) async {
      if (offline) throw http.ClientException('No network');
      return http.Response(
        jsonEncode([
          {'id': 'need-1', 'titre': 'Réparer une porte'},
        ]),
        200,
      );
    });
    final api = Api(
      baseUrl: 'https://kwatajob.test',
      client: client,
      internetAccessCheck: () async => false,
    );

    final firstResponse = await api.get('/api/besoins', cache: true);
    offline = true;
    final offlineResponse = await api.get('/api/besoins', cache: true);

    expect(offlineResponse, firstResponse);
    expect(api.connectionIssue.value, ConnectionIssue.noInternet);
    client.close();
  });

  test(
    'shows server error when internet works but backend is unavailable',
    () async {
      var backendUnavailable = false;
      final client = MockClient((request) async {
        if (backendUnavailable) return http.Response('Unavailable', 503);
        return http.Response(jsonEncode([]), 200);
      });
      final api = Api(
        baseUrl: 'https://kwatajob.test',
        client: client,
        internetAccessCheck: () async => true,
      );

      await api.get('/api/produits', cache: true);
      backendUnavailable = true;
      final cachedResponse = await api.get('/api/produits', cache: true);

      expect(cachedResponse, isEmpty);
      expect(api.connectionIssue.value, ConnectionIssue.serverUnavailable);
      client.close();
    },
  );

  test('uses distinct clear messages for offline and server errors', () {
    expect(
      connectionIssueMessage(ConnectionIssue.noInternet),
      contains('Vous n’avez pas de connexion Internet'),
    );
    expect(
      connectionIssueMessage(ConnectionIssue.serverUnavailable),
      contains('Une erreur est survenue'),
    );
  });
}
