import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../components/common.dart';
import '../components/professional_sections.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class AuthorProfilePage extends StatefulWidget {
  const AuthorProfilePage({
    required this.userId,
    required this.name,
    this.canManage = false,
    super.key,
  });
  final String userId;
  final String name;
  final bool canManage;

  @override
  State<AuthorProfilePage> createState() => _AuthorProfilePageState();
}

class _AuthorProfilePageState extends State<AuthorProfilePage> {
  late Future<dynamic> profile = api.get(
    '/api/profils/utilisateur/${widget.userId}',
    cache: true,
  );
  late Future<dynamic> company = api.get(
    '/api/entreprises/utilisateur/${widget.userId}',
    cache: true,
  );
  late Future<dynamic> publications = api.get(
    '/api/publications/auteur/${widget.userId}',
    cache: true,
  );
  late Future<dynamic> products = api.get(
    '/api/produits/utilisateur/${widget.userId}',
    cache: true,
  );
  late Future<dynamic> needs = api.get(
    '/api/besoins/utilisateur/${widget.userId}',
    cache: true,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.name)),
    body: Column(
      children: [
        Flexible(
          flex: 4,
          child: SingleChildScrollView(
            child: FutureBuilder<dynamic>(
              future: profile,
              builder: (_, snapshot) {
                final data = snapshot.data as Map<String, dynamic>?;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Column(
                    children: [
                      _profileAvatar(data?['photoUrl']?.toString()),
                      const SizedBox(height: 8),
                      Text(
                        data?['nom']?.toString() ?? widget.name,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        data?['ville']?.toString() ?? 'Cameroun',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      if (data?['type'] != null) ...[
                        const SizedBox(height: 4),
                        Chip(
                          avatar: Icon(
                            data?['type'] == 'ENTREPRISE'
                                ? Icons.business_outlined
                                : Icons.person_outline,
                            size: 16,
                          ),
                          label: Text(
                            data?['type'] == 'ENTREPRISE'
                                ? 'Entreprise'
                                : 'Particulier',
                          ),
                        ),
                      ],
                      if (data?['secteur'] != null &&
                          data!['secteur'].toString().isNotEmpty)
                        Text(
                          data['secteur'].toString(),
                          style: const TextStyle(
                            color: green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (data?['bio'] != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          data!['bio'].toString(),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (data != null) ...[
                        const SizedBox(height: 10),
                        StatusBadges(data),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ProfileStory(data),
                        ),
                        if (data['type'] == 'ENTREPRISE') ...[
                          const SizedBox(height: 8),
                          FutureBuilder<dynamic>(
                            future: company,
                            builder: (_, companySnapshot) {
                              if (companySnapshot.hasError) {
                                return const Text(
                                  'La page entreprise est momentanément indisponible.',
                                  textAlign: TextAlign.center,
                                );
                              }
                              final companyData =
                                  companySnapshot.data as Map<String, dynamic>?;
                              if (companyData == null) {
                                return const SizedBox.shrink();
                              }
                              return CompanyCard(
                                companyData,
                                onOpenSite: () => _openCompanySite(
                                  companyData['siteWeb']?.toString() ?? '',
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                      if (data?['telephone'] != null) ...[
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () =>
                              _contact(data!['telephone'].toString()),
                          icon: const Icon(Icons.phone_outlined),
                          label: const Text('Contacter'),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star, color: yellow, size: 18),
                          Text(' ${data?['noteMoyenne'] ?? 'Nouveau'}'),
                          const SizedBox(width: 20),
                          Text('${data?['nbAvis'] ?? 0} avis'),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                const TabBar(
                  tabs: [
                    Tab(text: 'Réalisations'),
                    Tab(text: 'Produits'),
                    Tab(text: 'Besoins'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _PublicationsTab(
                        future: publications,
                        canManage: widget.canManage,
                        userId: widget.userId,
                        onDeleted: () => setState(
                          () => publications = api.get(
                            '/api/publications/auteur/${widget.userId}',
                          ),
                        ),
                      ),
                      _ProductsTab(
                        future: products,
                        canManage: widget.canManage,
                        userId: widget.userId,
                        onDeleted: () => setState(
                          () => products = api.get(
                            '/api/produits/utilisateur/${widget.userId}',
                          ),
                        ),
                      ),
                      _NeedsTab(
                        future: needs,
                        canManage: widget.canManage,
                        userId: widget.userId,
                        onDeleted: () => setState(
                          () => needs = api.get(
                            '/api/besoins/utilisateur/${widget.userId}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _profileAvatar(String? photoUrl) => CircleAvatar(
    radius: 42,
    backgroundColor: paleYellow,
    backgroundImage: photoUrl == null
        ? null
        : NetworkImage(api.resolveMediaUrl(photoUrl)),
    child: photoUrl == null
        ? const Icon(Icons.person, size: 44, color: orange)
        : null,
  );

  Future<void> _contact(String telephone) async {
    final uri = Uri(scheme: 'tel', path: telephone);
    if (!await launchUrl(uri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d’ouvrir le téléphone.')),
        );
      }
    }
  }

  Future<void> _openCompanySite(String rawUrl) async {
    final value = rawUrl.trim();
    if (value.isEmpty) return;
    final uri = Uri.tryParse(
      value.startsWith('http://') || value.startsWith('https://')
          ? value
          : 'https://$value',
    );
    if (uri == null || !await launchUrl(uri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d’ouvrir le site web.')),
        );
      }
    }
  }
}

class _PublicationsTab extends StatefulWidget {
  const _PublicationsTab({
    required this.future,
    required this.canManage,
    required this.userId,
    required this.onDeleted,
  });
  final Future<dynamic> future;
  final bool canManage;
  final String userId;
  final VoidCallback onDeleted;

  @override
  State<_PublicationsTab> createState() => _PublicationsTabState();
}

class _PublicationsTabState extends State<_PublicationsTab> {
  bool _showInactive = false;

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: widget.future,
    builder: (_, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting)
        return const Center(child: CircularProgressIndicator());
      final all = (snapshot.data as List?) ?? [];
      final data = all.where((item) {
        final publication = item as Map<String, dynamic>;
        final inactive = publication['statut']?.toString() == 'MASQUEE';
        return _showInactive ? inactive : !inactive;
      }).toList();
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Actives')),
                ButtonSegment(value: true, label: Text('Inactives')),
              ],
              selected: {_showInactive},
              onSelectionChanged: (selection) =>
                  setState(() => _showInactive = selection.first),
            ),
          ),
          Expanded(child: _publicationGrid(context, data)),
        ],
      );
    },
  );

  Widget _publicationGrid(BuildContext context, List<dynamic> data) {
    if (data.isEmpty) {
      return const Empty(
        icon: Icons.photo_library_outlined,
        text: 'Aucune réalisation dans cette catégorie.',
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: data.length,
      itemBuilder: (_, index) {
        final item = data[index] as Map<String, dynamic>;
        final url = item['mediaUrl']?.toString();
        final image = url == null
            ? const ColoredBox(color: paleYellow)
            : Image.network(
                api.resolveMediaUrl(url),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: paleYellow),
              );
        return Stack(
          fit: StackFit.expand,
          children: [
            image,
            if (widget.canManage)
              Positioned(
                right: 2,
                top: 2,
                child: IconButton(
                  onPressed: () => _delete(context, item['id']),
                  icon: const Icon(Icons.delete_outline, color: red),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _delete(BuildContext context, dynamic id) async {
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer cette réalisation ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await api.delete('/api/publications/$id?userId=${widget.userId}');
      widget.onDeleted();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : $error')),
        );
      }
    }
  }
}

class _ProductsTab extends StatelessWidget {
  const _ProductsTab({
    required this.future,
    required this.canManage,
    required this.userId,
    required this.onDeleted,
  });
  final Future<dynamic> future;
  final bool canManage;
  final String userId;
  final VoidCallback onDeleted;
  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: future,
    builder: (_, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting)
        return const Center(child: CircularProgressIndicator());
      final data = (snapshot.data as List?) ?? [];
      if (data.isEmpty)
        return const Empty(
          icon: Icons.storefront_outlined,
          text: 'Aucun produit publié.',
        );
      return ListView(
        padding: const EdgeInsets.all(12),
        children: data.map((item) {
          final product = item as Map<String, dynamic>;
          return Card(
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.shopping_bag_outlined, color: orange),
              title: Text(product['titre']?.toString() ?? 'Produit'),
              subtitle: Text(product['ville']?.toString() ?? 'Cameroun'),
              trailing: canManage
                  ? IconButton(
                      onPressed: () async {
                        final confirmed = await _confirmDelete(
                          context,
                          'Supprimer ce produit ?',
                        );
                        if (!confirmed) return;
                        try {
                          await api.delete(
                            '/api/produits/${product['id']}?userId=$userId',
                          );
                          onDeleted();
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Suppression impossible : $error',
                                ),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.delete_outline, color: red),
                    )
                  : Text(
                      product['prix'] == null
                          ? 'Sur demande'
                          : '${product['prix']} FCFA',
                    ),
            ),
          );
        }).toList(),
      );
    },
  );
}

class _NeedsTab extends StatelessWidget {
  const _NeedsTab({
    required this.future,
    required this.canManage,
    required this.userId,
    required this.onDeleted,
  });
  final Future<dynamic> future;
  final bool canManage;
  final String userId;
  final VoidCallback onDeleted;
  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: future,
    builder: (_, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting)
        return const Center(child: CircularProgressIndicator());
      final data = (snapshot.data as List?) ?? [];
      if (data.isEmpty)
        return const Empty(
          icon: Icons.work_outline,
          text: 'Aucun besoin publié.',
        );
      return ListView(
        padding: const EdgeInsets.all(12),
        children: data.map((item) {
          final need = item as Map<String, dynamic>;
          return Card(
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.work_outline, color: orange),
              title: Text(need['titre']?.toString() ?? 'Besoin'),
              subtitle: Text(need['metier']?.toString() ?? 'Service'),
              trailing: canManage
                  ? IconButton(
                      onPressed: () async {
                        final confirmed = await _confirmDelete(
                          context,
                          'Supprimer ce besoin ?',
                        );
                        if (!confirmed) return;
                        try {
                          await api.delete(
                            '/api/besoins/${need['id']}?userId=$userId',
                          );
                          onDeleted();
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Suppression impossible : $error',
                                ),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.delete_outline, color: red),
                    )
                  : Text(need['statut']?.toString() ?? 'OUVERT'),
            ),
          );
        }).toList(),
      );
    },
  );
}

Future<bool> _confirmDelete(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    ) ??
    false;
