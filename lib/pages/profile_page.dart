import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../components/common.dart';
import '../components/professional_sections.dart';
import '../components/register_dialog.dart';
import '../components/wallet_password_dialog.dart';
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
  late Future<dynamic> account;
  late Future<dynamic> ambassadorInvitations;
  Future<dynamic>? company;

  @override
  void initState() {
    super.initState();
    profile = loadProfile();
    account = widget.userId == null ? Future.value(null) : loadAccount();
    ambassadorInvitations = widget.userId == null
        ? Future.value(null)
        : loadAmbassadorInvitations();
    publications = api.get(
      '/api/publications/auteur/${widget.userId}',
      cache: true,
    );
  }

  Future<dynamic> loadProfile() => api.getProfile(widget.userId!, cache: true);

  Future<dynamic> loadAccount() =>
      api.get('/api/users/${widget.userId}/code-promo');

  Future<dynamic> loadAmbassadorInvitations() =>
      api.get('/api/ambassadeurs/utilisateur/${widget.userId}');

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: Header(
              'Mon profil',
              subtitle: 'Votre identité et vos compétences sur WARAP.',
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
                  'Rejoignez WARAP',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Créez votre compte avec votre numéro de téléphone pour publier, envoyer une candidature et utiliser votre portefeuille.',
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
                  name: data['nom']?.toString() ?? 'Membre WARAP',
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
                        company = null;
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
                const SizedBox(height: 12),
                StatusBadges(data),
                if (data['type'] != 'ENTREPRISE') ...[_ambassadorInvitations()],
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ProfileStory(data),
                  ),
                ),
                if (data['type'] == 'ENTREPRISE') ...[
                  const SizedBox(height: 8),
                  _companySection(),
                ],
                const SizedBox(height: 14),
                _myPublications(),
              ],
            );
          },
        ),
        _promoCodeSection(),
        const SizedBox(height: 20),
        ProfileAction(
          Icons.badge_outlined,
          'Compléter mon profil',
          'Présentation, ville et compétences',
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
                company = null;
                publications = api.get(
                  '/api/publications/auteur/${widget.userId}',
                );
              });
            }
          },
        ),
        ProfileAction(
          Icons.account_balance_wallet_outlined,
          'Mon portefeuille',
          'Solde, dépôts, retraits et opérations',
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

  Widget _promoCodeSection() => FutureBuilder<dynamic>(
    future: account,
    builder: (_, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const SizedBox.shrink();
      }
      if (snapshot.hasError || snapshot.data is! Map<String, dynamic>) {
        return Card(
          child: ListTile(
            leading: const Icon(Icons.card_giftcard_outlined),
            title: const Text('Code promo indisponible'),
            trailing: IconButton(
              onPressed: () => setState(() => account = loadAccount()),
              icon: const Icon(Icons.refresh),
              tooltip: 'Réessayer',
            ),
          ),
        );
      }
      final data = snapshot.data as Map<String, dynamic>;
      final code = data['codePromo']?.toString() ?? '';
      if (code.isEmpty) return const SizedBox.shrink();
      return Card(
        child: ListTile(
          leading: const Icon(Icons.card_giftcard_outlined),
          title: const Text('Mon code promo unique'),
          subtitle: SelectableText(
            code,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.copy),
            tooltip: 'Copier le code',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Code promo copié.')),
                );
              }
            },
          ),
        ),
      );
    },
  );

  Widget _ambassadorInvitations() => FutureBuilder<dynamic>(
    future: ambassadorInvitations,
    builder: (_, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting ||
          snapshot.data is! List) {
        if (!snapshot.hasError) return const SizedBox.shrink();
        return Card(
          child: ListTile(
            title: const Text('Invitations d’ambassadeur indisponibles'),
            trailing: IconButton(
              onPressed: () => setState(
                () => ambassadorInvitations = loadAmbassadorInvitations(),
              ),
              icon: const Icon(Icons.refresh),
            ),
          ),
        );
      }
      final invitations = (snapshot.data as List)
          .whereType<Map<String, dynamic>>()
          .where((invitation) => invitation['statut'] == 'EN_ATTENTE')
          .toList();
      if (invitations.isEmpty) return const SizedBox.shrink();
      return Column(
        children: invitations.map(_ambassadorInvitationCard).toList(),
      );
    },
  );

  Widget _ambassadorInvitationCard(Map<String, dynamic> invitation) {
    final pending = invitation['statut'] == 'EN_ATTENTE';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pending
                  ? 'Invitation de ${invitation['entreprise'] ?? 'une entreprise'}'
                  : 'Ambassadeur de ${invitation['entreprise'] ?? 'une entreprise'}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text('Votre commission : ${invitation['commissionPercent']} %'),
            Text(
              'Réduction proposée au client : ${invitation['discountPercent']} %',
            ),
            if (pending) ...[
              const SizedBox(height: 10),
              const Text(
                'Pour valider cette demande, appuyez sur « Accepter » puis confirmez votre mot de passe.',
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _respondToAmbassadorInvitation(
                        invitation,
                        accept: false,
                      ),
                      child: const Text('Refuser'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _respondToAmbassadorInvitation(
                        invitation,
                        accept: true,
                      ),
                      child: const Text('Accepter'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _respondToAmbassadorInvitation(
    Map<String, dynamic> invitation, {
    required bool accept,
  }) async {
    final invitationId = invitation['id']?.toString();
    if (invitationId == null || widget.userId == null) return;
    final password = await requestWalletPassword(
      context,
      title: accept ? 'Accepter l’invitation' : 'Refuser l’invitation',
      message: 'Confirmez votre identité pour répondre à cette entreprise.',
    );
    if (password == null || !mounted) return;
    try {
      await api.put('/api/ambassadeurs/$invitationId/reponse', {
        'userId': widget.userId,
        'accepter': accept,
      }, walletPassword: password);
      if (!mounted) return;
      setState(() => ambassadorInvitations = loadAmbassadorInvitations());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept ? 'Invitation acceptée.' : 'Invitation refusée.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  Widget _companySection() {
    company ??= api.get('/api/entreprises/utilisateur/${widget.userId}');
    return FutureBuilder<dynamic>(
      future: company,
      builder: (_, snapshot) {
        if (snapshot.hasError) {
          return TextButton.icon(
            onPressed: () => setState(
              () => company = api.get(
                '/api/entreprises/utilisateur/${widget.userId}',
              ),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer de charger la page entreprise'),
          );
        }
        if (snapshot.data is! Map<String, dynamic>) {
          return const SizedBox.shrink();
        }
        final companyData = snapshot.data as Map<String, dynamic>;
        return CompanyCard(
          companyData,
          onOpenSite: () =>
              _openCompanySite(companyData['siteWeb']?.toString() ?? ''),
        );
      },
    );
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
                            color: paleYellow,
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
                              child: ColoredBox(color: paleYellow),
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
        backgroundColor: paleYellow,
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
