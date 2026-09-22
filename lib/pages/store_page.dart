import 'package:flutter/material.dart';
import 'dart:async';

import '../components/common.dart';
import '../components/purchase_dialog.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import 'product_detail_page.dart';

class StorePage extends StatefulWidget {
  const StorePage({required this.userId, super.key});
  final String userId;
  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  late Future<dynamic> products;
  Timer? refreshTimer;
  final search = TextEditingController();
  String query = '';
  @override
  void initState() {
    super.initState();
    products = api.get('/api/produits');
    refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    if (!mounted) return;
    try {
      final result = await api.get('/api/produits');
      if (mounted) setState(() => products = Future<dynamic>.value(result));
    } catch (_) {
      // Keep the current products visible when the server is temporarily unavailable.
    }
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Header(
        'La boutique',
        subtitle: 'Achetez et proposez des produits près de chez vous.',
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          decoration: InputDecoration(
            hintText: 'Rechercher dans la boutique',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => query = search.text.trim().toLowerCase()),
              icon: const Icon(Icons.tune),
            ),
          ),
          controller: search,
          textInputAction: TextInputAction.search,
          onChanged: (value) =>
              setState(() => query = value.trim().toLowerCase()),
          onSubmitted: (value) =>
              setState(() => query = value.trim().toLowerCase()),
        ),
      ),
      const SizedBox(height: 14),
      Expanded(
        child: FutureBuilder<dynamic>(
          future: products,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting)
              return const Center(child: CircularProgressIndicator());
            if (snapshot.hasError)
              return const Empty(
                icon: Icons.store_outlined,
                text: 'La boutique sera disponible dès que le serveur répond.',
              );
            final data = (snapshot.data as List?) ?? [];
            if (data.isEmpty)
              return const Empty(
                icon: Icons.storefront_outlined,
                text: 'Aucun produit publié pour le moment.',
              );
            final filtered = data.where((item) {
              if (query.isEmpty) return true;
              final product = item as Map<String, dynamic>;
              final text =
                  '${product['titre']} ${product['categorie']} ${product['ville']}'
                      .toLowerCase();
              return text.contains(query);
            }).toList();
            return GridView.builder(
              padding: const EdgeInsets.all(20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: .72,
              ),
              itemCount: filtered.length,
              itemBuilder: (_, i) => ProductCard(
                filtered[i] as Map<String, dynamic>,
                buyerId: widget.userId,
              ),
            );
          },
        ),
      ),
    ],
  );
}

class ProductCard extends StatelessWidget {
  const ProductCard(this.data, {required this.buyerId, super.key});
  final Map<String, dynamic> data;
  final String buyerId;
  @override
  Widget build(BuildContext context) {
    final photos = data['photos'] as List?;
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailPage(data: data, buyerId: buyerId),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: photos != null && photos.isNotEmpty
                  ? Image.network(
                      api.resolveMediaUrl(photos.first.toString()),
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const MediaPlaceholder(),
                    )
                  : const MediaPlaceholder(),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['titre']?.toString() ?? 'Produit',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    data['prix'] == null
                        ? 'Prix sur demande'
                        : '${data['prix']} FCFA',
                    style: const TextStyle(
                      color: orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    data['ville']?.toString() ?? 'Cameroun',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  Text(
                    data['vendeurNom']?.toString() ?? 'Vendeur KwataJob',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed:
                          data['vendeurId'] == null || data['prix'] == null
                          ? null
                          : () => showDialog(
                              context: context,
                              builder: (_) => PurchaseDialog(
                                buyerId: buyerId,
                                sellerId: data['vendeurId'].toString(),
                                productTitle:
                                    data['titre']?.toString() ?? 'Produit',
                                amount: (data['prix'] as num).toDouble(),
                              ),
                            ),
                      style: FilledButton.styleFrom(backgroundColor: green),
                      child: const Text('Acheter'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
