import 'package:flutter/material.dart';

import '../components/common.dart';
import '../services/api.dart';
import 'chat_room_page.dart';

class ProductConversationsPage extends StatefulWidget {
  const ProductConversationsPage({required this.userId, super.key});
  final String userId;

  @override
  State<ProductConversationsPage> createState() =>
      _ProductConversationsPageState();
}

class _ProductConversationsPageState extends State<ProductConversationsPage> {
  late Future<List<Map<String, dynamic>>> conversations;

  @override
  void initState() {
    super.initState();
    conversations = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final results = await Future.wait([
      api.get('/api/conversations/utilisateur/${widget.userId}'),
      api.get('/api/produits'),
    ]);
    final rawMessages = results[0] is List ? results[0] as List : <dynamic>[];
    final rawProducts = results[1] is List ? results[1] as List : <dynamic>[];
    final products = <String, Map<String, dynamic>>{
      for (final item in rawProducts)
        if (item is Map<String, dynamic> && item['id'] != null)
          item['id'].toString(): item,
    };

    final latest = <String, Map<String, dynamic>>{};
    for (final raw in rawMessages) {
      if (raw is! Map<String, dynamic>) continue;
      final productId = raw['produitId']?.toString();
      if (productId == null) continue;
      final sender = _user(raw['expediteur']);
      final recipient = _user(raw['destinataire']);
      final other = sender['id']?.toString() == widget.userId
          ? recipient
          : sender;
      final key = '$productId:${other['id']}';
      if (!latest.containsKey(key)) {
        latest[key] = {
          'message': raw,
          'product': products[productId],
          'other': other,
        };
      }
    }
    return latest.values.toList();
  }

  Map<String, dynamic> _user(dynamic value) =>
      value is Map<String, dynamic> ? value : <String, dynamic>{};

  String _name(Map<String, dynamic> user) {
    final profile = _user(user['profil']);
    return profile['nom']?.toString() ??
        user['telephone']?.toString() ??
        'Utilisateur';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Messages produits'),
      actions: [
        IconButton(
          onPressed: () => setState(() {
            conversations = _load();
          }),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Column(
      children: [
        const PaymentSafetyNotice(),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: conversations,
            builder: (_, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Impossible de charger les messages.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return const Center(
                  child: Text('Aucune discussion produit pour le moment.'),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, index) {
                  final item = items[index];
                  final message = item['message'] as Map<String, dynamic>;
                  final product = item['product'] as Map<String, dynamic>?;
                  final other = item['other'] as Map<String, dynamic>;
                  final productId = message['produitId'].toString();
                  return ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.shopping_bag_outlined),
                    ),
                    title: Text(product?['titre']?.toString() ?? 'Produit'),
                    subtitle: Text(
                      '${_name(other)}\n${message['contenu'] ?? ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChatRoomPage(
                          userId: widget.userId,
                          otherUserId: other['id'].toString(),
                          productId: productId,
                          title: 'Discussion produit',
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
