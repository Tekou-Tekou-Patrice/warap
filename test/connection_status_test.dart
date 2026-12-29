import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kwatajob/services/connection_status.dart';

void main() {
  testWidgets('shows the offline message in the connection banner', (
    tester,
  ) async {
    final issue = ValueNotifier(ConnectionIssue.noInternet);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ConnectionStatusBanner(issue: issue)),
      ),
    );

    expect(
      find.textContaining('Vous n’avez pas de connexion Internet'),
      findsOneWidget,
    );

    issue.value = ConnectionIssue.serverUnavailable;
    await tester.pump();
    expect(find.textContaining('Une erreur est survenue'), findsOneWidget);
    issue.dispose();
  });
}
