import 'package:flutter/material.dart';

import '../components/common.dart';
import '../components/creation_sheets.dart';
import '../components/publish_sheet.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import 'author_profile_page.dart';
import 'ambassador_management_page.dart';
import 'product_conversations_page.dart';
import 'responses_page.dart';
import 'company_events_page.dart';

class CompanyDashboardPage extends StatefulWidget {
  const CompanyDashboardPage({required this.userId, super.key});
  final String userId;

  @override
  State<CompanyDashboardPage> createState() => _CompanyDashboardPageState();
}

class _CompanyDashboardPageState extends State<CompanyDashboardPage> {
  late Future<_CompanyDashboardData> dashboard;

  @override
  void initState() {
    super.initState();
    dashboard = _loadDashboard();
  }

  Future<_CompanyDashboardData> _loadDashboard() async {
    final profile = await api.getProfile(widget.userId, cache: true);
    if (profile['type'] != 'ENTREPRISE') {
      throw StateError('Cet espace est réservé aux entreprises.');
    }

    final results = await Future.wait<dynamic>([
      api.get('/api/entreprises/utilisateur/${widget.userId}', cache: true),
      api.get('/api/publications/auteur/${widget.userId}', cache: true),
      api.get('/api/produits/utilisateur/${widget.userId}', cache: true),
      api.get('/api/besoins/utilisateur/${widget.userId}', cache: true),
      api.get('/api/conversations/utilisateur/${widget.userId}'),
    ]);
    final company = results[0] is Map<String, dynamic>
        ? results[0] as Map<String, dynamic>
        : <String, dynamic>{};
    final publications = _maps(results[1]);
    final products = _maps(results[2]);
    final needs = _maps(results[3]);
    final conversations = _maps(results[4]);

    final applicationLists = await Future.wait(
      needs
          .where((need) => need['id'] != null)
          .map((need) => api.get('/api/candidatures/besoin/${need['id']}')),
    );
    final applicationCount = applicationLists.fold<int>(
      0,
      (total, items) => total + (items is List ? items.length : 0),
    );

    final productIds = products
        .where((product) => product['id'] != null)
        .map((product) => product['id'].toString())
        .toSet();
    final customerConversations = <String>{};
    for (final conversation in conversations) {
      final productId = conversation['produitId']?.toString();
      if (productId == null || !productIds.contains(productId)) continue;
      final sender = _asMap(conversation['expediteur']);
      final recipient = _asMap(conversation['destinataire']);
      final otherId = sender['id']?.toString() == widget.userId
          ? recipient['id']?.toString()
          : sender['id']?.toString();
      if (otherId != null) customerConversations.add('$productId:$otherId');
    }

    final openNeeds = needs.where((need) {
      final status = need['statut']?.toString().toUpperCase();
      return status == null ||
          status.isEmpty ||
          const {'OUVERT', 'ACTIVE', 'EN_COURS'}.contains(status);
    }).length;
    final likes = publications.fold<int>(
      0,
      (total, publication) =>
          total +
          (num.tryParse(publication['likesCount']?.toString() ?? '')?.toInt() ??
              0),
    );

    return _CompanyDashboardData(
      profile: profile,
      company: company,
      productCount: products.length,
      publicationCount: publications.length,
      openNeedCount: openNeeds,
      applicationCount: applicationCount,
      customerConversationCount: customerConversations.length,
      likesCount: likes,
    );
  }

  List<Map<String, dynamic>> _maps(dynamic value) => value is List
      ? value.whereType<Map<String, dynamic>>().toList()
      : <Map<String, dynamic>>[];

  Map<String, dynamic> _asMap(dynamic value) =>
      value is Map<String, dynamic> ? value : <String, dynamic>{};

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Espace entreprise')),
    body: FutureBuilder<_CompanyDashboardData>(
      future: dashboard,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          if (snapshot.error is StateError) {
            return const Locked(
              icon: Icons.business_outlined,
              title: 'Espace réservé aux entreprises',
              text:
                  'Ce tableau de bord est disponible uniquement avec un compte entreprise.',
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 48, color: orange),
                  const SizedBox(height: 12),
                  const Text(
                    'Impossible de charger les données de votre entreprise.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () =>
                        setState(() {
                          dashboard = _loadDashboard();
                        }),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data!;
        return RefreshIndicator(
          onRefresh: () async => setState(() {
            dashboard = _loadDashboard();
          }),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              _welcome(data),
              const SizedBox(height: 20),
              const Text(
                'Votre activité',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.35,
                children: [
                  _MetricCard(
                    icon: Icons.storefront_outlined,
                    label: 'Produits en ligne',
                    value: data.productCount,
                    color: orange,
                  ),
                  _MetricCard(
                    icon: Icons.work_outline,
                    label: 'Missions ouvertes',
                    value: data.openNeedCount,
                    color: green,
                  ),
                  _MetricCard(
                    icon: Icons.mark_email_unread_outlined,
                    label: 'Candidatures reçues',
                    value: data.applicationCount,
                    color: yellow,
                  ),
                  _MetricCard(
                    icon: Icons.chat_bubble_outline,
                    label: 'Discussions clients',
                    value: data.customerConversationCount,
                    color: red,
                  ),
                  _MetricCard(
                    icon: Icons.photo_library_outlined,
                    label: 'Réalisations publiées',
                    value: data.publicationCount,
                    color: green,
                  ),
                  _MetricCard(
                    icon: Icons.favorite_border,
                    label: 'J’aime reçus',
                    value: data.likesCount,
                    color: red,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Développez votre activité',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Présentez vos offres, trouvez des clients et recrutez des professionnels.',
              ),
              const SizedBox(height: 12),
              _action(
                icon: Icons.add_business_outlined,
                title: 'Mettre un produit en vente',
                subtitle: 'Présentez vos produits dans la boutique.',
                onTap: () =>
                    _openSheet(PublishProductSheet(userId: widget.userId)),
              ),
              _action(
                icon: Icons.post_add_outlined,
                title: 'Publier une mission',
                subtitle:
                    'Trouvez les compétences dont votre entreprise a besoin.',
                onTap: () =>
                    _openSheet(PublishNeedSheet(userId: widget.userId)),
              ),
              _action(
                icon: Icons.campaign_outlined,
                title: 'Partager une réalisation',
                subtitle: 'Faites découvrir votre savoir-faire dans le fil.',
                onTap: () => _openSheet(PublishSheet(userId: widget.userId)),
              ),
              _action(
                icon: Icons.school_outlined,
                title: 'Formations et séminaires',
                subtitle:
                    'Créez des activités gratuites ou payantes et suivez les inscriptions.',
                onTap: () =>
                    _push(CompanyEventsPage(companyUserId: widget.userId)),
              ),
              _action(
                icon: Icons.forum_outlined,
                title: 'Échanger avec vos clients',
                subtitle: 'Retrouvez les discussions sur vos produits.',
                onTap: () =>
                    _push(ProductConversationsPage(userId: widget.userId)),
              ),
              _action(
                icon: Icons.people_outline,
                title: 'Gérer les candidatures',
                subtitle: 'Consultez les réponses à vos missions.',
                onTap: () => _push(ResponsesPage(userId: widget.userId)),
              ),
              _action(
                icon: Icons.campaign_outlined,
                title: 'Gérer les ambassadeurs',
                subtitle:
                    'Invitez des membres et définissez leur commission et la remise client.',
                onTap: () => _push(
                  AmbassadorManagementPage(entrepriseUserId: widget.userId),
                ),
              ),
              _action(
                icon: Icons.badge_outlined,
                title: 'Voir ma vitrine publique',
                subtitle: 'Consultez votre page comme la voient vos clients.',
                onTap: () => _push(
                  AuthorProfilePage(
                    userId: widget.userId,
                    name: data.profile['nom']?.toString() ?? 'Mon entreprise',
                    canManage: true,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _welcome(_CompanyDashboardData data) {
    final name = data.profile['nom']?.toString() ?? 'Votre entreprise';
    final sector =
        data.company['secteur']?.toString() ??
        data.profile['secteur']?.toString() ??
        '';
    final verified = data.profile['badgeVerifie'] == true;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: green.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: green,
            foregroundColor: Colors.white,
            child: Icon(Icons.business_outlined),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (sector.isNotEmpty) Text(sector),
              ],
            ),
          ),
          if (verified)
            const Tooltip(
              message: 'Entreprise vérifiée',
              child: Icon(Icons.verified, color: green),
            ),
        ],
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Card(
    elevation: 0,
    child: ListTile(
      onTap: onTap,
      leading: Icon(icon, color: orange),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
    ),
  );

  Future<void> _openSheet(Widget sheet) async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => sheet,
    );
    if (created == true && mounted) {
      setState(() {
        dashboard = _loadDashboard();
      });
    }
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      setState(() {
        dashboard = _loadDashboard();
      });
    }
  }
}

class _CompanyDashboardData {
  const _CompanyDashboardData({
    required this.profile,
    required this.company,
    required this.productCount,
    required this.publicationCount,
    required this.openNeedCount,
    required this.applicationCount,
    required this.customerConversationCount,
    required this.likesCount,
  });

  final Map<String, dynamic> profile;
  final Map<String, dynamic> company;
  final int productCount;
  final int publicationCount;
  final int openNeedCount;
  final int applicationCount;
  final int customerConversationCount;
  final int likesCount;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ],
      ),
    ),
  );
}
