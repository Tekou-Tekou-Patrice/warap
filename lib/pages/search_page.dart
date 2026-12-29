import 'dart:async';

import 'package:flutter/material.dart';

import '../components/common.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import 'author_profile_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({required this.currentUserId, super.key});
  final String currentUserId;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final controller = TextEditingController();
  String query = '';
  bool loading = false;
  List<dynamic> profiles = [];
  List<dynamic> companies = [];
  String? error;
  Timer? searchDebounce;
  int searchRequest = 0;

  @override
  void initState() {
    super.initState();
    search();
  }

  @override
  void dispose() {
    searchDebounce?.cancel();
    controller.dispose();
    super.dispose();
  }

  Future<void> search() async {
    searchDebounce?.cancel();
    final request = ++searchRequest;
    setState(() {
      loading = true;
      error = null;
      query = controller.text.trim();
    });
    try {
      final encoded = Uri.encodeQueryComponent(query);
      final results = await Future.wait([
        api.get('/api/profils?query=$encoded&type=PARTICULIER', cache: true),
        api.get('/api/entreprises?query=$encoded', cache: true),
      ]);
      if (mounted && request == searchRequest) {
        setState(() {
          profiles = (results[0] as List?) ?? [];
          companies = (results[1] as List?) ?? [];
        });
      }
    } catch (e) {
      if (mounted && request == searchRequest) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted && request == searchRequest) {
        setState(() => loading = false);
      }
    }
  }

  void _scheduleSearch(String value) {
    query = value.trim();
    searchDebounce?.cancel();
    searchDebounce = Timer(const Duration(milliseconds: 350), search);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Rechercher')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => search(),
            onChanged: _scheduleSearch,
            decoration: InputDecoration(
              hintText: 'Nom, métier, ville ou secteur',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: search,
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
        ),
        Expanded(
          child: DefaultTabController(
            length: 2,
            child: Column(
              children: [
                const TabBar(
                  tabs: [
                    Tab(icon: Icon(Icons.people_outline), text: 'Profils'),
                    Tab(
                      icon: Icon(Icons.business_outlined),
                      text: 'Entreprises',
                    ),
                  ],
                ),
                Expanded(
                  child: loading
                      ? const Center(child: CircularProgressIndicator())
                      : error != null
                      ? Center(child: Text(error!))
                      : TabBarView(children: [_profilesTab(), _companiesTab()]),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _profilesTab() {
    if (profiles.isEmpty) {
      return Empty(
        icon: Icons.person_search_outlined,
        text: query.isEmpty
            ? 'Aucun profil disponible.'
            : 'Aucun profil trouvé pour « $query ».',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: profiles.length,
      itemBuilder: (_, index) {
        final profile = profiles[index] as Map<String, dynamic>;
        final name = profile['nom']?.toString() ?? 'Profil sans nom';
        return Card(
          elevation: 0,
          child: ListTile(
            onTap: profile['userId'] == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AuthorProfilePage(
                        userId: profile['userId'].toString(),
                        name: name,
                      ),
                    ),
                  ),
            leading: _avatar(profile['photoUrl']?.toString(), Icons.person),
            title: Text(name),
            subtitle: Text(
              '${profile['ville'] ?? 'Cameroun'} · ${(profile['titre']?.toString() ?? '').isNotEmpty ? profile['titre'] : (profile['bio'] ?? 'Profil WARAP')}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        );
      },
    );
  }

  Widget _companiesTab() {
    if (companies.isEmpty) {
      return Empty(
        icon: Icons.business_outlined,
        text: query.isEmpty
            ? 'Aucune entreprise enregistrée.'
            : 'Aucune entreprise trouvée pour « $query ».',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: companies.length,
      itemBuilder: (_, index) {
        final company = companies[index] as Map<String, dynamic>;
        return Card(
          elevation: 0,
          child: ListTile(
            onTap: company['userId'] == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AuthorProfilePage(
                        userId: company['userId'].toString(),
                        name: company['nom']?.toString() ?? 'Entreprise',
                      ),
                    ),
                  ),
            leading: _avatar(company['logoUrl']?.toString(), Icons.business),
            title: Text(company['nom']?.toString() ?? 'Entreprise'),
            subtitle: Text(
              '${company['ville'] ?? 'Cameroun'} · ${company['secteur'] ?? 'Secteur non renseigné'}',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
          ),
        );
      },
    );
  }

  Widget _avatar(String? url, IconData fallback) {
    if (url == null || url.isEmpty) {
      return CircleAvatar(
        backgroundColor: orange.withValues(alpha: .2),
        child: Icon(fallback, color: orange),
      );
    }
    return CircleAvatar(
      backgroundImage: NetworkImage(api.resolveMediaUrl(url)),
    );
  }
}
