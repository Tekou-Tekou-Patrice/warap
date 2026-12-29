import 'package:flutter_test/flutter_test.dart';
import 'package:kwatajob/services/need_categories.dart';

void main() {
  test('lit les catégories administrées, sans doublons ni catégorie Tous', () {
    expect(parseNeedCategories('Ménage\r\nMaçonnerie\nMénage\nTous\n '), [
      'Ménage',
      'Maçonnerie',
    ]);
  });

  test('accepte une liste vide ou absente', () {
    expect(parseNeedCategories(' \n '), isEmpty);
    expect(parseNeedCategories(null), isEmpty);
  });
}
