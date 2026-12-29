import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kwatajob/components/wallet_password_dialog.dart';

void main() {
  testWidgets('submits the password and disposes the controller safely', (
    tester,
  ) async {
    String? password;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                password = await requestWalletPassword(context);
              },
              child: const Text('Open password dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open password dialog'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'secret');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(password, 'secret');
    expect(tester.takeException(), isNull);
  });
}
