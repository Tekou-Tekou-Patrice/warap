import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kwatajob/components/professional_sections.dart';
import 'package:kwatajob/theme/app_theme.dart';

void main() {
  testWidgets('Le profil professionnel affiche compétences et expérience', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileStory({
            'competences': 'Électricité, Installation',
            'experience': 'Cinq ans dans le bâtiment.',
            'formation': 'Formation professionnelle',
          }),
        ),
      ),
    );

    expect(find.text('Compétences'), findsOneWidget);
    expect(find.text('Électricité'), findsOneWidget);
    expect(find.text('Installation'), findsOneWidget);
    expect(find.text('Cinq ans dans le bâtiment.'), findsOneWidget);
    expect(find.text('Formation professionnelle'), findsOneWidget);
  });

  testWidgets('Le profil entreprise ne reçoit pas le badge de mission', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusBadges({
            'type': 'ENTREPRISE',
            'ouvertAuxMissions': true,
            'badgeVerifie': true,
          }),
        ),
      ),
    );

    expect(find.text('Entreprise'), findsOneWidget);
    expect(find.text('Vérifié'), findsOneWidget);
    expect(find.text('Ouvert aux missions'), findsNothing);
  });

  test('Le thème clair et sombre utilisent le vert, le jaune et le rouge', () {
    for (final theme in [buildAppTheme(), buildDarkTheme()]) {
      expect(theme.colorScheme.primary, green);
      expect(theme.colorScheme.secondary, yellow);
      expect(theme.colorScheme.tertiary, red);
      expect(theme.colorScheme.error, red);
    }
  });
}
