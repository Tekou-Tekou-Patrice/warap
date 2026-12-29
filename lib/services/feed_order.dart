import 'dart:math';

List<dynamic>? _sessionFeed;

List<dynamic>? get cachedSessionFeed => _sessionFeed;

void cacheSessionFeed(List<dynamic> publications) {
  _sessionFeed = List<dynamic>.of(publications);
}

void clearCachedSessionFeed() {
  _sessionFeed = null;
}

List<dynamic> shuffleFeed(
  List<dynamic> publications, {
  String? visiblePublicationId,
  int visibleIndex = 0,
  Random? random,
}) {
  final shuffled = List<dynamic>.of(publications)..shuffle(random);
  if (visiblePublicationId == null || shuffled.isEmpty) return shuffled;

  final currentIndex = shuffled.indexWhere(
    (publication) =>
        publication is Map &&
        publication['id']?.toString() == visiblePublicationId,
  );
  if (currentIndex < 0) return shuffled;

  final targetIndex = visibleIndex.clamp(0, shuffled.length - 1);
  final currentPublication = shuffled[targetIndex];
  shuffled[targetIndex] = shuffled[currentIndex];
  shuffled[currentIndex] = currentPublication;
  return shuffled;
}
