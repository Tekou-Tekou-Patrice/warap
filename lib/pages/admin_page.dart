import 'package:flutter/material.dart';

import '../components/wallet_password_dialog.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({required this.userId, super.key});
  final String userId;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? overview;
  Map<String, dynamic>? wallet;
  Map<String, dynamic>? settings;
  Map<String, dynamic>? adminAnalytics;
  List<dynamic> announcementHistory = [];
  List<dynamic> productPurchases = [];
  String? purchaseError;
  String? adminDataError;
  String? adminPassword;
  bool hideWalletBalance = true;
  bool loadingPurchases = true;
  bool loadingAdminData = false;
  bool sendingAnnouncement = false;
  bool loading = true;
  bool saving = false;
  late final TabController tabs;
  final videoPrice = TextEditingController();
  final individualPrice = TextEditingController();
  final businessPrice = TextEditingController();
  final annualPrice = TextEditingController();
  final commission = TextEditingController();
  final freeLimit = TextEditingController();
  final orangeNumber = TextEditingController();
  final announcementTitle = TextEditingController();
  final announcementMessage = TextEditingController();
  String announcementChannel = 'APP';

  Map<String, String> get _adminHeaders => {
    'X-Admin-User-Id': widget.userId,
    'X-Admin-Password': adminPassword ?? '',
  };

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 4, vsync: this);
    load();
  }

  @override
  void dispose() {
    tabs.dispose();
    videoPrice.dispose();
    individualPrice.dispose();
    businessPrice.dispose();
    annualPrice.dispose();
    commission.dispose();
    freeLimit.dispose();
    orangeNumber.dispose();
    announcementTitle.dispose();
    announcementMessage.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final results = await Future.wait([
        api.get('/api/admin/overview'),
        api.get('/api/admin/settings'),
      ]);
      final loadedSettings = results[1] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        overview = results[0] as Map<String, dynamic>;
        wallet = null;
        hideWalletBalance = true;
        settings = loadedSettings;
        videoPrice.text =
            loadedSettings['individualPublicationPrice']?.toString() ?? '';
        individualPrice.text =
            loadedSettings['individualMonthlyPrice']?.toString() ?? '';
        businessPrice.text =
            loadedSettings['businessMonthlyPrice']?.toString() ?? '';
        annualPrice.text =
            loadedSettings['businessAnnualPrice']?.toString() ?? '';
        commission.text =
            loadedSettings['transactionCommissionPercent']?.toString() ?? '';
        freeLimit.text =
            loadedSettings['freePublicationLimit']?.toString() ?? '';
        orangeNumber.text = loadedSettings['orangeNumber']?.toString() ?? '';
        loading = false;
      });
      await loadProductPurchases();
    } catch (error) {
      if (mounted) {
        setState(() => loading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Admin inaccessible : $error')));
      }
    }
  }

  Future<void> loadAdminData() async {
    if (adminAnalytics != null || loadingAdminData) return;
    var password = adminPassword;
    if (password == null) {
      password = await requestWalletPassword(
        context,
        title: 'Vérification administrateur',
        message:
            'Confirmez votre mot de passe pour consulter les données privées.',
      );
      if (password == null || !mounted) return;
    }
    setState(() {
      loadingAdminData = true;
      adminDataError = null;
      adminPassword = password;
    });
    try {
      final results = await Future.wait([
        api.get('/api/admin/analytics', extraHeaders: _adminHeaders),
        api.get('/api/admin/announcements', extraHeaders: _adminHeaders),
      ]);
      if (!mounted) return;
      setState(() {
        adminAnalytics = results[0] as Map<String, dynamic>;
        announcementHistory = results[1] as List<dynamic>;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        adminPassword = null;
        adminDataError = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => loadingAdminData = false);
    }
  }

  Future<void> loadProductPurchases() async {
    if (mounted) setState(() => loadingPurchases = true);
    try {
      final result =
          await api.get('/api/admin/achats-produits') as List<dynamic>;
      if (mounted) {
        setState(() {
          productPurchases = result;
          purchaseError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => purchaseError = error.toString());
    } finally {
      if (mounted) setState(() => loadingPurchases = false);
    }
  }

  Future<void> _toggleAdminWallet() async {
    if (!hideWalletBalance) {
      setState(() {
        hideWalletBalance = true;
        wallet = null;
      });
      return;
    }
    final password = await requestWalletPassword(
      context,
      title: 'Afficher le solde administrateur',
    );
    if (password == null || !mounted) return;
    try {
      final result =
          await api.get(
                '/api/wallets/${widget.userId}',
                walletPassword: password,
              )
              as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          wallet = result;
          hideWalletBalance = false;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Mot de passe refusé : $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        bottom: TabBar(
          controller: tabs,
          isScrollable: true,
          onTap: (_) => loadAdminData(),
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_outlined), text: 'Résumé'),
            Tab(icon: Icon(Icons.people_outline), text: 'Utilisateurs'),
            Tab(icon: Icon(Icons.insights_outlined), text: 'Contenu'),
            Tab(icon: Icon(Icons.campaign_outlined), text: 'Annonces'),
          ],
        ),
      ),
      body: TabBarView(
        controller: tabs,
        children: [
          _overviewTab(),
          _usersTab(),
          _contentTab(),
          _announcementsTab(),
        ],
      ),
    );
  }

  Widget _overviewTab() => RefreshIndicator(
    onRefresh: load,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _walletCard(),
        const SizedBox(height: 18),
        if (overview != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _stat('Utilisateurs', overview!['users']),
                  _stat('Profils', overview!['profiles']),
                  _stat('Produits', overview!['products']),
                  _stat('Besoins', overview!['announces']),
                  _stat('Publications', overview!['publications']),
                ],
              ),
            ),
          ),
        const SizedBox(height: 18),
        const Text(
          'Configuration des frais',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        _field(videoPrice, 'Frais par vidéo (FCFA)'),
        _field(individualPrice, 'Abonnement particulier / mois'),
        _field(businessPrice, 'Abonnement entreprise / mois'),
        _field(annualPrice, 'Abonnement entreprise / an'),
        _field(commission, 'Commission transaction (%)'),
        _field(freeLimit, 'Publications gratuites'),
        _field(orangeNumber, 'Numéro Orange Money de réception'),
        const Text(
          'Le montant et le code OM sont saisis par chaque utilisateur au moment du dépôt.',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: saving ? null : saveSettings,
          style: FilledButton.styleFrom(
            backgroundColor: green,
            minimumSize: const Size.fromHeight(52),
          ),
          child: saving
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text('Enregistrer la configuration'),
        ),
      ],
    ),
  );

  Widget _adminDataLoading() => Center(
    child: loadingAdminData
        ? const CircularProgressIndicator()
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                adminDataError ??
                    'Confirmez votre mot de passe administrateur pour consulter ces données.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: loadAdminData,
                child: const Text('Charger les données'),
              ),
            ],
          ),
  );

  Widget _usersTab() {
    final users = adminAnalytics?['users'] as List? ?? const [];
    if (adminAnalytics == null) return _adminDataLoading();
    return RefreshIndicator(
      onRefresh: _refreshAdminData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Tous les utilisateurs · ${users.length}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...users.map((user) {
            if (user is! Map) return const SizedBox.shrink();
            final name = user['name']?.toString() ?? 'Utilisateur';
            final phone =
                user['phone']?.toString() ?? 'Téléphone non renseigné';
            final email = user['email']?.toString();
            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(name),
                subtitle: Text(
                  [
                    phone,
                    if (email != null && email.isNotEmpty) email,
                  ].join(' · '),
                ),
                trailing: Text(
                  _formatDate(user['registeredAt']),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            );
          }),
          if (users.isEmpty) const Text('Aucun utilisateur enregistré.'),
        ],
      ),
    );
  }

  Widget _contentTab() {
    if (adminAnalytics == null) return _adminDataLoading();
    final products = adminAnalytics!['products'] as List? ?? const [];
    final publications = adminAnalytics!['publications'] as List? ?? const [];
    return RefreshIndicator(
      onRefresh: _refreshAdminData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Produits · ${products.length}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...products.map(_adminProductCard),
          const SizedBox(height: 16),
          Text(
            'Publications et vidéos · ${publications.length}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...publications.map(_adminPublicationCard),
          const SizedBox(height: 16),
          Text(
            'Achats enregistrés · ${adminAnalytics!['purchases'] ?? 0}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          if (loadingPurchases) const LinearProgressIndicator(),
          if (!loadingPurchases && purchaseError != null)
            Text('Impossible de charger les achats : $purchaseError'),
          if (!loadingPurchases &&
              purchaseError == null &&
              productPurchases.isEmpty)
            const Text('Aucun achat de produit enregistré.'),
          ...productPurchases.map(_productPurchaseCard),
        ],
      ),
    );
  }

  Widget _announcementsTab() {
    if (adminAnalytics == null) return _adminDataLoading();
    return RefreshIndicator(
      onRefresh: _refreshAdminData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Envoyer une annonce à tous les utilisateurs',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Les annonces dans l’application sont enregistrées dans la base et apparaissent dans les notifications. '
            'L’e-mail nécessite un SMTP configuré côté serveur. Les SMS ne sont pas encore configurés.',
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: announcementChannel,
            decoration: const InputDecoration(labelText: 'Canal'),
            items: const [
              DropdownMenuItem(value: 'APP', child: Text('Application')),
              DropdownMenuItem(value: 'EMAIL', child: Text('E-mail')),
              DropdownMenuItem(
                value: 'APP_AND_EMAIL',
                child: Text('Application + e-mail'),
              ),
              DropdownMenuItem(
                value: 'SMS',
                enabled: false,
                child: Text('SMS — fournisseur à configurer'),
              ),
            ],
            onChanged: sendingAnnouncement
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => announcementChannel = value);
                    }
                  },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: announcementTitle,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Titre',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: announcementMessage,
            minLines: 4,
            maxLines: 8,
            maxLength: 4000,
            decoration: const InputDecoration(
              labelText: 'Message',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: sendingAnnouncement ? null : _sendAnnouncement,
            icon: sendingAnnouncement
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_outlined),
            label: const Text('Envoyer à tous'),
            style: FilledButton.styleFrom(
              backgroundColor: green,
              minimumSize: const Size.fromHeight(50),
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Historique des annonces',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...announcementHistory.map(_campaignCard),
        ],
      ),
    );
  }

  Future<void> _refreshAdminData() async {
    setState(() {
      adminAnalytics = null;
      adminDataError = null;
    });
    await loadAdminData();
    await loadProductPurchases();
  }

  Future<void> _sendAnnouncement() async {
    final title = announcementTitle.text.trim();
    final message = announcementMessage.text.trim();
    if (title.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Renseignez le titre et le message.')),
      );
      return;
    }
    var password = adminPassword;
    if (password == null) {
      password = await requestWalletPassword(
        context,
        title: 'Confirmer l’envoi',
        message:
            'Confirmez votre mot de passe administrateur pour envoyer cette annonce.',
      );
      if (password == null || !mounted) return;
      setState(() => adminPassword = password);
    }
    setState(() => sendingAnnouncement = true);
    try {
      final result =
          await api.post(
                '/api/admin/announcements',
                {
                  'title': title,
                  'message': message,
                  'channel': announcementChannel,
                },
                extraHeaders: {
                  'X-Admin-User-Id': widget.userId,
                  'X-Admin-Password': password,
                },
              )
              as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        announcementHistory = [
          result,
          ...announcementHistory,
        ].take(20).toList();
        announcementTitle.clear();
        announcementMessage.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Annonce envoyée : ${result['appSent'] ?? 0} dans l’application, '
            '${result['emailSent'] ?? 0} e-mails. '
            '${result['emailSkipped'] ?? 0} sans adresse e-mail, '
            '${result['emailFailed'] ?? 0} échec(s).',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      if (message.contains('Vérification administrateur')) {
        setState(() => adminPassword = null);
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Envoi impossible : $message')));
    } finally {
      if (mounted) setState(() => sendingAnnouncement = false);
    }
  }

  Widget _adminProductCard(dynamic value) {
    if (value is! Map) return const SizedBox.shrink();
    final title = value['title']?.toString() ?? 'Produit';
    final category = value['category']?.toString() ?? 'Catégorie inconnue';
    final seller = value['seller']?.toString() ?? 'Vendeur';
    final views = value['views'] ?? 0;
    final purchases = value['purchases'] ?? 0;
    final price = value['price'] == null
        ? 'Prix sur demande'
        : '${value['price']} FCFA';
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.storefront_outlined)),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '$seller · $category · $price\n$views vues · $purchases achat(s)',
        ),
        isThreeLine: true,
        trailing: Icon(
          Icons.trending_up,
          color: (views as num) > 0 || (purchases as num) > 0
              ? green
              : Colors.grey,
        ),
      ),
    );
  }

  Widget _adminPublicationCard(dynamic value) {
    if (value is! Map) return const SizedBox.shrink();
    final type = value['type']?.toString() ?? 'Publication';
    final author = value['author']?.toString() ?? 'Auteur';
    final description = value['description']?.toString().trim() ?? '';
    final excerpt = description.length > 90
        ? '${description.substring(0, 90)}…'
        : description;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            type == 'VIDEO' ? Icons.play_arrow : Icons.image_outlined,
          ),
        ),
        title: Text(
          excerpt.isEmpty ? type : excerpt,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '$author · $type · ${value['views'] ?? 0} vues · '
          '${value['likes'] ?? 0} j’aime · ${value['shares'] ?? 0} partages',
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _campaignCard(dynamic value) {
    if (value is! Map) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.campaign_outlined, color: green),
        title: Text(value['title']?.toString() ?? 'Annonce'),
        subtitle: Text(
          '${value['channel'] ?? 'APP'} · ${value['appSent'] ?? 0} notification(s) '
          '· ${value['emailSent'] ?? 0} e-mail(s) · '
          '${value['emailFailed'] ?? 0} échec(s) · '
          '${_formatDate(value['createdAt'])}',
        ),
        isThreeLine: true,
      ),
    );
  }

  String _formatDate(dynamic value) {
    if (value == null) return '';
    final date = DateTime.tryParse(value.toString());
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _walletCard() => Card(
    color: const Color(0xFF243447),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Portefeuille administrateur',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            hideWalletBalance
                ? '•••••• FCFA'
                : '${wallet?['solde'] ?? '—'} FCFA',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              onPressed: _toggleAdminWallet,
              color: Colors.white,
              tooltip: hideWalletBalance
                  ? 'Afficher le solde'
                  : 'Masquer le solde',
              icon: Icon(
                hideWalletBalance
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Les frais d’abonnement et les commissions configurées sont versés sur ce portefeuille.',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    ),
  );

  Widget _productPurchaseCard(dynamic purchase) {
    if (purchase is! Map) return const SizedBox.shrink();
    String display(dynamic value, String fallback) {
      if (value is Map) {
        value = value['nom'] ?? value['titre'] ?? value['telephone'];
      }
      final text = value?.toString().trim();
      return text == null || text.isEmpty || text == 'null' ? fallback : text;
    }

    final buyer = display(
      purchase['acheteurNom'] ??
          purchase['clientNom'] ??
          purchase['nomClient'] ??
          purchase['acheteur'] ??
          purchase['client'],
      'Client',
    );
    final seller = display(
      purchase['vendeurNom'] ?? purchase['nomVendeur'] ?? purchase['vendeur'],
      'Vendeur',
    );
    final product = display(
      purchase['produitNom'] ??
          purchase['nomProduit'] ??
          purchase['titreProduit'] ??
          purchase['produit'],
      'Produit',
    );
    final amount = display(
      purchase['montant'] ?? purchase['somme'] ?? purchase['prix'],
      '—',
    );
    final phone =
        purchase['acheteurTelephone'] ??
        purchase['clientTelephone'] ??
        purchase['telephoneClient'] ??
        (purchase['acheteur'] is Map
            ? (purchase['acheteur'] as Map)['telephone']
            : null) ??
        '';
    final receiptValue = purchase['produitRecu'];
    final received =
        receiptValue == true ||
        receiptValue?.toString().toLowerCase() == 'oui' ||
        receiptValue?.toString().toLowerCase() == 'true';
    final date =
        purchase['dateAchat'] ?? purchase['date'] ?? purchase['createdAt'];
    return Card(
      child: ListTile(
        leading: Icon(
          received ? Icons.check_circle_outline : Icons.error_outline,
          color: received ? green : Colors.orange,
        ),
        title: Text('$product · $amount FCFA'),
        subtitle: Text(
          'Client : $buyer${phone.toString().isEmpty ? '' : ' ($phone)'} · '
          'Vendeur : $seller · Produit reçu : ${received ? 'Oui' : 'Non'}'
          '${date == null ? '' : ' · $date'}',
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _stat(String label, dynamic value) => Chip(
    label: Text('$label : ${value ?? 0}'),
    avatar: const Icon(Icons.analytics_outlined, size: 18),
  );

  Widget _field(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
    ),
  );

  Future<void> saveSettings() async {
    setState(() => saving = true);
    try {
      await api.put('/api/admin/settings', {
        'platformName': settings?['platformName'] ?? 'WARAP',
        'contactPhone': settings?['contactPhone'],
        'secondaryPhone': settings?['secondaryPhone'],
        'whatsapp': settings?['whatsapp'],
        'mtnNumber': settings?['mtnNumber'],
        'mtnName': settings?['mtnName'],
        'mtnEnabled': settings?['mtnEnabled'] ?? true,
        'orangeNumber': orangeNumber.text.trim(),
        'orangeName': settings?['orangeName'],
        'orangeEnabled': settings?['orangeEnabled'] ?? true,
        'freePublicationLimit': int.tryParse(freeLimit.text) ?? 10,
        'individualPublicationPrice': double.tryParse(videoPrice.text) ?? 500,
        'individualMonthlyPrice': double.tryParse(individualPrice.text) ?? 5000,
        'businessMonthlyPrice': double.tryParse(businessPrice.text) ?? 10000,
        'businessAnnualPrice': double.tryParse(annualPrice.text) ?? 100000,
        'transactionCommissionPercent': double.tryParse(commission.text) ?? 10,
        'adminUserId': settings?['adminUserId'],
      });
      await load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Configuration enregistrée.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enregistrement impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}
