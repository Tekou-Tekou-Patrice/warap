import 'package:flutter/material.dart';

import '../components/publication_card.dart';
import '../services/api.dart';
import '../services/feed_order.dart';

class FeedPage extends StatefulWidget {
  const FeedPage({this.userId, super.key});
  final String? userId;

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  late Future<dynamic> feed;
  final PageController pageController = PageController();
  List<dynamic> currentPublications = [];
  int activeIndex = 0;
  bool refreshing = false;

  @override
  void initState() {
    super.initState();
    feed = _loadFeed();
  }

  Future<List<dynamic>> _loadFeed() async {
    final cached = cachedSessionFeed;
    if (cached != null) {
      currentPublications = cached;
      return cached;
    }
    final response = await api.get('/api/publications/feed', cache: true);
    final source = (response as List?) ?? [];
    currentPublications = shuffleFeed(source);
    cacheSessionFeed(currentPublications);
    return currentPublications;
  }

  Future<void> refresh() async {
    if (!mounted || refreshing) return;
    refreshing = true;
    try {
      final response = await api.get('/api/publications/feed', cache: true);
      final source = (response as List?) ?? [];
      String? visiblePublicationId;
      if (activeIndex < currentPublications.length) {
        final visiblePublication = currentPublications[activeIndex];
        if (visiblePublication is Map) {
          visiblePublicationId = visiblePublication['id']?.toString();
        }
      }
      final shuffled = shuffleFeed(
        source,
        visiblePublicationId: visiblePublicationId,
        visibleIndex: activeIndex,
      );
      cacheSessionFeed(shuffled);
      if (mounted) {
        setState(() {
          currentPublications = shuffled;
          activeIndex = shuffled.isEmpty
              ? 0
              : activeIndex.clamp(0, shuffled.length - 1);
          feed = Future<List<dynamic>>.value(shuffled);
        });
      }
    } catch (_) {
      // Keep the current feed visible when the server is temporarily unavailable.
    } finally {
      refreshing = false;
    }
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: feed,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return const Center(
          child: Text(
            'Aucune donnée enregistrée pour le moment. Vérifiez votre connexion Internet ou réessayez plus tard.',
            textAlign: TextAlign.center,
          ),
        );
      }
      final data = (snapshot.data as List?) ?? [];
      if (data.isEmpty) {
        return const Center(child: Text('Aucune réalisation pour le moment.'));
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 78),
        child: RefreshIndicator(
          onRefresh: refresh,
          child: PageView.builder(
            controller: pageController,
            scrollDirection: Axis.vertical,
            itemCount: data.length,
            onPageChanged: (index) => setState(() => activeIndex = index),
            itemBuilder: (_, index) {
              final publication = data[index] as Map<String, dynamic>;
              return PublicationCard(
                publication,
                key: ValueKey(publication['id'] ?? index),
                currentUserId: widget.userId,
                isActive: index == activeIndex,
              );
            },
          ),
        ),
      );
    },
  );
}
