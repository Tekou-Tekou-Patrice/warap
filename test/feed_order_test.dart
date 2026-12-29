import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kwatajob/services/feed_order.dart';

void main() {
  setUp(clearCachedSessionFeed);

  final publications = [
    {'id': 'one'},
    {'id': 'two'},
    {'id': 'three'},
    {'id': 'four'},
  ];

  test('mélange les publications reçues', () {
    final shuffled = shuffleFeed(publications, random: Random(4));

    expect(shuffled, isNot(equals(publications)));
    expect(
      shuffled.map((item) => item['id']).toSet(),
      publications.map((item) => item['id']).toSet(),
    );
  });

  test(
    'garde la publication affichée à la même position après actualisation',
    () {
      const visibleIndex = 2;
      final shuffled = shuffleFeed(
        publications,
        visiblePublicationId: 'three',
        visibleIndex: visibleIndex,
        random: Random(9),
      );

      expect(shuffled[visibleIndex]['id'], 'three');
      expect(
        shuffled.map((item) => item['id']).toSet(),
        publications.map((item) => item['id']).toSet(),
      );
    },
  );

  test('conserve le même ordre en mémoire de session', () {
    final shuffled = shuffleFeed(publications, random: Random(21));
    cacheSessionFeed(shuffled);

    expect(cachedSessionFeed, shuffled);
    expect(identical(cachedSessionFeed, shuffled), isFalse);
  });
}
