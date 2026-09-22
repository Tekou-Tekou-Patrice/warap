import 'package:flutter/material.dart';
import '../components/purchase_dialog.dart';
import 'chat_room_page.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class ProductDetailPage extends StatelessWidget {
  const ProductDetailPage({
    required this.data,
    required this.buyerId,
    super.key,
  });
  final Map<String, dynamic> data;
  final String buyerId;

  String? get sellerPhotoUrl {
    final candidates = [
      data['vendeurPhotoUrl'],
      data['photoUrl'],
      data['profilPhotoUrl'],
      data['logoUrl'],
      data['vendeurLogoUrl'],
    ];

    for (final candidate in candidates) {
      final value = candidate?.toString();
      if (value != null && value.isNotEmpty && value != 'null') {
        return value;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final photos = (data['photos'] as List?) ?? [];
    final seller = data['vendeurNom']?.toString() ?? 'Vendeur KwataJob';
    return Scaffold(
      appBar: AppBar(title: const Text('Détail du produit')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (photos.isNotEmpty)
            SizedBox(
              height: 280,
              child: PageView(
                children: photos
                    .map(
                      (photo) => Image.network(
                        api.resolveMediaUrl(photo.toString()),
                        fit: BoxFit.cover,
                      ),
                    )
                    .toList(),
              ),
            )
          else
            const ProductMediaPlaceholder(),
          const SizedBox(height: 18),
          Text(
            data['titre']?.toString() ?? 'Produit',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            data['prix'] == null ? 'Prix sur demande' : '${data['prix']} FCFA',
            style: const TextStyle(
              color: orange,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFFFE3CB),
              backgroundImage: sellerPhotoUrl == null
                  ? null
                  : NetworkImage(api.resolveMediaUrl(sellerPhotoUrl!)),
              child: sellerPhotoUrl == null
                  ? const Icon(Icons.person, color: orange)
                  : null,
            ),
            title: Text(seller),
            subtitle: Text(
              '${data['ville'] ?? 'Cameroun'} · ${data['categorie'] ?? 'Produit'}',
            ),
          ),
          if (data['vendeurId'] != null && data['id'] != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatRoomPage(
                    userId: buyerId,
                    otherUserId: data['vendeurId'].toString(),
                    productId: data['id'].toString(),
                    title: 'Discussion avec $seller',
                  ),
                ),
              ),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Discuter de la livraison ou du retrait'),
            ),
          ],
          const Divider(),
          Text(
            data['description']?.toString() ?? 'Aucune description.',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: data['vendeurId'] == null || data['prix'] == null
                ? null
                : () => showDialog(
                    context: context,
                    builder: (_) => PurchaseDialog(
                      buyerId: buyerId,
                      sellerId: data['vendeurId'].toString(),
                      productTitle: data['titre']?.toString() ?? 'Produit',
                      amount: (data['prix'] as num).toDouble(),
                    ),
                  ),
            style: FilledButton.styleFrom(backgroundColor: green),
            child: const Text('Acheter ce produit'),
          ),
        ],
      ),
    );
  }
}

class ProductMediaPlaceholder extends StatelessWidget {
  const ProductMediaPlaceholder({super.key});
  @override
  Widget build(BuildContext context) => Container(
    height: 240,
    color: const Color(0xFFFFE9D6),
    child: const Icon(Icons.image_outlined, size: 58, color: orange),
  );
}
