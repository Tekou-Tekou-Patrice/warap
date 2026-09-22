import 'package:flutter/material.dart';

import '../components/common.dart';
import '../components/register_dialog.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import 'author_profile_page.dart';
import 'edit_profile_page.dart';
import 'profile_setup_page.dart';
import 'wallet_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    required this.userId,
    required this.onRegistered,
    required this.onLogout,
    required this.darkMode,
    required this.onToggleTheme,
    super.key,
  });

  final String? userId;
  final ValueChanged<String> onRegistered;
  final VoidCallback onLogout;
  final bool darkMode;
  final VoidCallback onToggleTheme;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<dynamic> profile;
  late Future<dynamic> publications;

  @override
  void initState() {
    super.initState();
    profile = loadProfile();
    publications = api.get('/api/publications/auteur/${widget.userId}');
  }

  Future<dynamic> loadProfile() => api.getProfile(widget.userId!);

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: Header(
              'Mon profil',
              subtitle: 'Votre identité et vos compétences sur KwataJob.',
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
      if (widget.userId == null)
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.person_add_alt_1, size: 44, color: orange),
                const SizedBox(height: 14),
                const Text(
                  'Rejoignez KwataJob',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Créez votre compte avec votre numéro de téléphone pour publier, candidater et utiliser votre wallet.',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) =>
                          RegisterDialog(onRegistered: widget.onRegistered),
                    ),
                    child: const Text('Créer mon compte'),
                  ),
                ),
              ],
            ),
          ),
        )
      else ...[
        FutureBuilder<dynamic>(
          future: profile,
          builder: (_, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || snapshot.data == null) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      const Text(
                        'Votre profil n’a pas encore été chargé.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            setState(() => profile = loadProfile()),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Réessayer'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final data = snapshot.data as Map<String, dynamic>;
            return Column(
              children: [
                ProfileAvatar(
                  name: data['nom']?.toString() ?? 'Membre KwataJob',
                  photoUrl: data['photoUrl']?.toString(),
                  onEdit: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfilePage(userId: widget.userId!),
                      ),
                    );
                    if (mounted) {
                      setState(() {
                        profile = loadProfile();
                        publications = api.get(
                          '/api/publications/auteur/${widget.userId}',
                        );
                      });
                    }
                  },
                ),
                if ((data['bio']?.toString() ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      data['bio'].toString(),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 14),
                _myPublications(),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        ProfileAction(
          Icons.badge_outlined,
          'Compléter mon profil',
          'Nom, bio, ville et compétences',
          () async {
            dynamic currentProfile;
            try {
              currentProfile = await profile;
            } catch (_) {
              currentProfile = null;
            }
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => currentProfile == null
                    ? ProfileSetupPage(
                        userId: widget.userId!,
                        onDone: () => Navigator.of(context).pop(),
                      )
                    : EditProfilePage(userId: widget.userId!),
              ),
            );

            if (mounted) {
              setState(() {
                profile = loadProfile();
                publications = api.get(
                  '/api/publications/auteur/${widget.userId}',
                );
              });
            }
          },
        ),
        ProfileAction(
          Icons.account_balance_wallet_outlined,
          'Mon wallet',
          'Solde, dépôts, retraits et transactions',
          () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => WalletPage(userId: widget.userId),
            ),
          ),
        ),
        ProfileAction(
          Icons.collections_outlined,
          'Mes publications',
          'Voir mes réalisations, produits et besoins',
          () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AuthorProfilePage(
                userId: widget.userId!,
                name: 'Mes publications',
                canManage: true,
              ),
            ),
          ),
        ),
      ],
    ],
  );

  Widget _myPublications() => FutureBuilder<dynamic>(
    future: publications,
    builder: (_, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LinearProgressIndicator();
      }
      final items = (snapshot.data as List?) ?? [];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Mes réalisations',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            const Text('Aucune réalisation publiée pour le moment.')
          else
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final item = items[index] as Map<String, dynamic>;
                  final rawUrl = item['mediaUrl']?.toString();
                  final url =
                      rawUrl == null || rawUrl == 'null' || rawUrl.isEmpty
                      ? null
                      : rawUrl;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: url == null
                        ? const ColoredBox(
                            color: Color(0xFFFFE9D6),
                            child: SizedBox(
                              width: 110,
                              child: Icon(Icons.image_outlined, color: orange),
                            ),
                          )
                        : Image.network(
                            api.resolveMediaUrl(url),
                            width: 110,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox(
                              width: 110,
                              child: ColoredBox(color: Color(0xFFFFE9D6)),
                            ),
                          ),
                  );
                },
              ),
            ),
        ],
      );
    },
  );
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    required this.name,
    required this.onEdit,
    this.photoUrl,
    super.key,
  });

  final String name;
  final String? photoUrl;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      CircleAvatar(
        radius: 46,
        backgroundColor: const Color(0xFFFFE3CB),
        backgroundImage:
            photoUrl == null || photoUrl!.isEmpty || photoUrl == 'null'
            ? null
            : NetworkImage(api.resolveMediaUrl(photoUrl!)),
        child: photoUrl == null || photoUrl!.isEmpty || photoUrl == 'null'
            ? const Icon(Icons.person, size: 42, color: orange)
            : null,
      ),
      const SizedBox(height: 8),
      Text(
        name,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      TextButton(
        onPressed: onEdit,
        child: const Text('Ajouter ou modifier ma photo'),
      ),
    ],
  );
}
