import 'package:flutter/material.dart';
import 'dart:async';

import '../components/common.dart';
import '../components/creation_sheets.dart';
import '../services/api.dart';
import '../services/need_categories.dart';
import '../theme/app_theme.dart';
import 'need_detail_page.dart';

class NeedsPage extends StatefulWidget {
  const NeedsPage({required this.userId, super.key});
  final String userId;
  @override
  State<NeedsPage> createState() => _NeedsPageState();
}

class _NeedsPageState extends State<NeedsPage> {
  late Future<dynamic> needs;
  Timer? refreshTimer;
  final search = TextEditingController();
  String query = '';
  String category = 'Tous';
  late Future<List<String>> categories;

  @override
  void initState() {
    super.initState();
    needs = api.get('/api/besoins', cache: true);
    categories = loadNeedCategories().then((items) {
      if (!items.contains(category)) category = 'Tous';
      return items;
    });
    refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    if (!mounted) return;
    try {
      final result = await api.get('/api/besoins', cache: true);
      if (mounted) setState(() => needs = Future<dynamic>.value(result));
    } catch (_) {
      // Keep the current list visible when the server is temporarily unavailable.
    }
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    search.dispose();
    super.dispose();
  }

  void filter() {
    setState(() => query = search.text.trim().toLowerCase());
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Header(
        'Missions près de chez vous',
        subtitle:
            'Petites missions près de chez vous. Prenez-les tout de suite.',
      ),
      const PaymentSafetyNotice(margin: EdgeInsets.fromLTRB(20, 0, 20, 12)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          controller: search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => filter(),
          onChanged: (value) =>
              setState(() => query = value.trim().toLowerCase()),
          decoration: InputDecoration(
            hintText: 'Métier, quartier ou ville',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer la recherche',
                    onPressed: () {
                      search.clear();
                      filter();
                    },
                    icon: const Icon(Icons.clear),
                  ),
          ),
        ),
      ),
      FutureBuilder<List<String>>(
        future: categories,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text('Les catégories ne sont pas disponibles.'),
            );
          }
          final configuredCategories = snapshot.data ?? [];
          if (configuredCategories.isEmpty) return const SizedBox.shrink();
          final items = ['Tous', ...configuredCategories];
          return SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final item = items[index];
                return ChoiceChip(
                  label: Text(item),
                  selected: category == item,
                  onSelected: (_) => setState(() => category = item),
                );
              },
            ),
          );
        },
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _openNeedPublisher,
            icon: const Icon(Icons.add),
            label: const Text('Publier une mission'),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: FutureBuilder<dynamic>(
          future: needs,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting)
              return const Center(child: CircularProgressIndicator());
            if (snapshot.hasError)
              return const Empty(
                icon: Icons.wifi_off,
                text:
                    'Aucune mission enregistrée hors ligne. Vérifiez votre connexion ou réessayez plus tard.',
              );
            final source = (snapshot.data as List?) ?? [];
            final data = source.where((item) {
              final need = item as Map<String, dynamic>;
              final blob =
                  '${need['titre']} ${need['metier']} ${need['description']} ${need['ville']} ${need['quartier']}'
                      .toLowerCase();
              final matchesQuery = query.isEmpty || blob.contains(query);
              final matchesCategory =
                  category == 'Tous' || blob.contains(category.toLowerCase());
              return matchesQuery && matchesCategory;
            }).toList();
            if (data.isEmpty)
              return const Empty(
                icon: Icons.work_off_outlined,
                text: 'Aucune mission ouverte pour le moment.',
              );
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
              children: data
                  .map(
                    (e) => NeedCard(
                      e as Map<String, dynamic>,
                      userId: widget.userId,
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ),
    ],
  );

  Future<void> _openNeedPublisher() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PublishNeedSheet(userId: widget.userId),
    );
  }
}

class NeedCard extends StatelessWidget {
  const NeedCard(this.data, {required this.userId, super.key});
  final Map<String, dynamic> data;
  final String userId;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(
                label: Text(data['metier']?.toString() ?? 'Service'),
                labelStyle: const TextStyle(
                  color: orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (data['baraDuJour'] == true)
                const Chip(
                  label: Text('Mission du jour'),
                  backgroundColor: paleYellow,
                ),
              if ('${data['urgence']}'.toUpperCase() == 'HAUTE')
                const Chip(
                  label: Text('Urgent'),
                  backgroundColor: paleRed,
                  labelStyle: TextStyle(
                    color: red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if (data['demandeurDisponible'] == true)
                const Chip(label: Text('Disponible maintenant')),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            data['titre']?.toString() ?? 'Mission',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _requester(data),
          const SizedBox(height: 5),
          Text(
            data['description']?.toString() ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 18,
                color: Colors.grey,
              ),
              Flexible(
                child: Text(
                  [
                    data['ville']?.toString() ?? 'Ville non précisée',
                    if ((data['quartier']?.toString() ?? '').isNotEmpty)
                      data['quartier'].toString(),
                  ].join(' · '),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Spacer(),
              Text(
                data['budget'] == null ? 'À définir' : '${data['budget']} FCFA',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => NeedDetailPage(data: data, userId: userId),
                ),
              ),
              child: const Text('Répondre à cette mission'),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _requester(Map<String, dynamic> data) {
    final photo = data['demandeurPhotoUrl']?.toString();
    final hasPhoto = photo != null && photo.isNotEmpty && photo != 'null';
    return Row(
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: paleYellow,
          backgroundImage: hasPhoto
              ? NetworkImage(api.resolveMediaUrl(photo))
              : null,
          child: hasPhoto ? null : const Icon(Icons.person, color: orange),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data['demandeurNom']?.toString() ??
                    data['userTelephone']?.toString() ??
                    'Demandeur',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if ((data['demandeurTitre']?.toString() ?? '').isNotEmpty)
                Text(
                  data['demandeurTitre'].toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
