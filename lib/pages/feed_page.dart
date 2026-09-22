import 'package:flutter/material.dart';
import 'dart:async';

import '../components/publication_card.dart';
import '../services/api.dart';

class FeedPage extends StatefulWidget {
  const FeedPage({this.userId, super.key});
  final String? userId;

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  late Future<dynamic> feed;
  Timer? refreshTimer;

  @override
  void initState() {
    super.initState();
    feed = api.get('/api/publications/feed');
    refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    if (!mounted) return;
    try {
      final result = await api.get('/api/publications/feed');
      if (mounted) setState(() => feed = Future<dynamic>.value(result));
    } catch (_) {
      // Keep the current feed visible when the server is temporarily unavailable.
    }
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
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
          child: Text('Le feed sera disponible dès que le serveur répond.'),
        );
      }
      final data = (snapshot.data as List?) ?? [];
      if (data.isEmpty) {
        return const Center(child: Text('Aucune réalisation pour le moment.'));
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 78),
        child: RefreshIndicator(
          onRefresh: () async =>
              setState(() => feed = api.get('/api/publications/feed')),
          child: PageView.builder(
            scrollDirection: Axis.vertical,
            itemCount: data.length,
            itemBuilder: (_, index) => PublicationCard(
              data[index] as Map<String, dynamic>,
              currentUserId: widget.userId,
            ),
          ),
        ),
      );
    },
  );
}
