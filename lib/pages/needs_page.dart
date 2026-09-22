import 'package:flutter/material.dart';
import 'dart:async';

import '../components/common.dart';
import '../services/api.dart';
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
  @override
  void initState() {
    super.initState();
    needs = api.get('/api/besoins');
    refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    if (!mounted) return;
    try {
      final result = await api.get(
        query.isEmpty
            ? '/api/besoins'
            : '/api/besoins?metier=${Uri.encodeQueryComponent(query)}',
      );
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
    final value = search.text.trim();
    query = value.toLowerCase();
    setState(
      () => needs = api.get(
        value.isEmpty
            ? '/api/besoins'
            : '/api/besoins?metier=${Uri.encodeQueryComponent(value)}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Header(
        'Besoins autour de vous',
        subtitle: 'Trouvez une mission et proposez vos compétences.',
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          controller: search,
          onSubmitted: (_) => filter(),
          decoration: InputDecoration(
            hintText: 'Métier ou compétence',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              onPressed: filter,
              icon: const Icon(Icons.arrow_forward),
            ),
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
                text: 'Impossible de charger les besoins.',
              );
            final source = (snapshot.data as List?) ?? [];
            final data = source.where((item) {
              if (query.isEmpty) return true;
              final need = item as Map<String, dynamic>;
              return '${need['titre']} ${need['metier']} ${need['ville']}'
                  .toLowerCase()
                  .contains(query);
            }).toList();
            if (data.isEmpty)
              return const Empty(
                icon: Icons.work_off_outlined,
                text: 'Aucun besoin ouvert pour le moment.',
              );
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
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
          Row(
            children: [
              Chip(
                label: Text(data['metier']?.toString() ?? 'Service'),
                labelStyle: const TextStyle(
                  color: orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                data['statut']?.toString() ?? 'OUVERT',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Text(
            data['titre']?.toString() ?? 'Besoin de service',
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
              Text(data['ville']?.toString() ?? 'Ville non précisée'),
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
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => NeedDetailPage(data: data, userId: userId),
                ),
              ),
              child: const Text('Voir le besoin'),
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
          backgroundColor: const Color(0xFFFFE3CB),
          backgroundImage: hasPhoto
              ? NetworkImage(api.resolveMediaUrl(photo))
              : null,
          child: hasPhoto ? null : const Icon(Icons.person, color: orange),
        ),
        const SizedBox(width: 8),
        Text(
          data['demandeurNom']?.toString() ??
              data['userTelephone']?.toString() ??
              'Demandeur',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
