import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({required this.userId, super.key});
  final String userId;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  Map<String, dynamic>? overview;
  Map<String, dynamic>? wallet;
  Map<String, dynamic>? settings;
  bool loading = true;
  bool saving = false;
  final videoPrice = TextEditingController();
  final individualPrice = TextEditingController();
  final businessPrice = TextEditingController();
  final annualPrice = TextEditingController();
  final commission = TextEditingController();
  final freeLimit = TextEditingController();
  final adminUserId = TextEditingController();
  final orangeNumber = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final results = await Future.wait([
        api.get('/api/admin/overview'),
        api.get('/api/wallets/${widget.userId}'),
        api.get('/api/admin/settings'),
      ]);
      final loadedSettings = results[2] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        overview = results[0] as Map<String, dynamic>;
        wallet = results[1] as Map<String, dynamic>;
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
        adminUserId.text = loadedSettings['adminUserId']?.toString() ?? '';
        orangeNumber.text = loadedSettings['orangeNumber']?.toString() ?? '';
        loading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() => loading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Admin inaccessible : $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Administration')),
      body: RefreshIndicator(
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
                      _stat('Réalisations', overview!['publications']),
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
            _field(adminUserId, 'Identifiant du compte admin'),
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
      ),
    );
  }

  Widget _walletCard() => Card(
    color: const Color(0xFF243447),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Wallet administrateur',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            '${wallet?['solde'] ?? '—'} FCFA',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Les frais d’abonnement et les commissions configurées sont versés sur ce wallet.',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    ),
  );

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
        'platformName': settings?['platformName'] ?? 'KwataJob',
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
        'adminUserId': adminUserId.text.trim().isEmpty
            ? null
            : adminUserId.text.trim(),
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
