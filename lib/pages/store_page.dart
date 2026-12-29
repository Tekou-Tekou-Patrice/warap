import 'package:flutter/material.dart';
import 'dart:async';

import '../components/common.dart';
import '../components/creation_sheets.dart';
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
    products = api.get('/api/produits', cache: true);
    refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    if (!mounted) return;
    try {
      final result = await api.get('/api/produits', cache: true);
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
      const PaymentSafetyNotice(margin: EdgeInsets.fromLTRB(20, 0, 20, 12)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          decoration: InputDecoration(
            hintText: 'Rechercher dans la boutique',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer la recherche',
                    onPressed: () {
                      search.clear();
                      setState(() => query = '');
                    },
                    icon: const Icon(Icons.clear),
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
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _openProductPublisher,
            icon: const Icon(Icons.add),
            label: const Text('Publier un produit'),
          ),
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
                text:
                    'Aucun produit enregistré hors ligne. Vérifiez votre connexion ou réessayez plus tard.',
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
                  '${product['titre']} ${product['description']} '
                          '${product['categorie']} ${product['ville']} '
                          '${product['vendeurNom']}'
                      .toLowerCase();
              return text.contains(query);
            }).toList();
            if (filtered.isEmpty) {
              return Empty(
                icon: Icons.search_off,
                text: 'Aucun produit trouvé pour « ${search.text.trim()} ».',
              );
            }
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

  Future<void> _openProductPublisher() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PublishProductSheet(userId: widget.userId),
    );
  }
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
                    data['vendeurNom']?.toString() ?? 'Vendeur WARAP',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ProductDetailPage(data: data, buyerId: buyerId),
                        ),
                      ),
                      style: FilledButton.styleFrom(backgroundColor: green),
                      child: const Text('Voir le détail'),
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
