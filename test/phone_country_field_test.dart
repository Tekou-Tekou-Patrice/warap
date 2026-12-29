import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kwatajob/components/phone_country_field.dart';

void main() {
  test('formats national phone numbers with the selected country prefix', () {
    expect(phoneNumberForApi('690 00 00 00', 'CM'), '+237690000000');
    expect(phoneNumberForApi('+237 690 00 00 00', 'CM'), '+237690000000');
  });

  testWidgets('shows the Cameroon-only dropdown without layout overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhoneCountrySelector(
            selectedCountryCode: 'CM',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('🇨🇲 +237'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<PhoneCountry>));
    await tester.pumpAndSettle();

    expect(find.text('🇨🇲 Cameroun (+237)'), findsOneWidget);
    expect(find.text('🇨🇮 Côte d’Ivoire (+225)'), findsNothing);
  });
}
