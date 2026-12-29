import 'package:flutter/material.dart';

import '../components/wallet_password_dialog.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class AmbassadorSpacePage extends StatefulWidget {
  const AmbassadorSpacePage({required this.userId, super.key});

  final String userId;

  @override
  State<AmbassadorSpacePage> createState() => _AmbassadorSpacePageState();
}

class _AmbassadorSpacePageState extends State<AmbassadorSpacePage> {
  List<Map<String, dynamic>> _companies = [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadWithPassword());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Espace ambassadeur')),
    body: RefreshIndicator(
      onRefresh: _loadWithPassword,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Retrouvez les entreprises dont vous êtes ambassadeur et suivez les commissions générées par votre code promo.',
          ),
          const SizedBox(height: 14),
          if (_error != null) Text(_error!, style: const TextStyle(color: red)),
          if (_loading && !_loaded)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_loaded && _companies.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Aucune collaboration active pour le moment. Acceptez une invitation d’entreprise depuis votre profil pour rejoindre son programme ambassadeur.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ..._companies.map(_companyCard),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _loading ? null : _loadWithPassword,
            icon: const Icon(Icons.refresh),
            label: const Text('Actualiser'),
          ),
        ],
      ),
    ),
  );

  Widget _companyCard(Map<String, dynamic> company) {
    final active = company['statut'] == 'ACCEPTEE';
    final count = (company['nombreCommissions'] as num?)?.toInt() ?? 0;
    final total = (company['totalCommission'] as num?)?.toDouble() ?? 0;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: paleYellow,
                  child: Icon(Icons.business_outlined, color: orange),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    company['entreprise']?.toString() ?? 'Entreprise',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Chip(label: Text(active ? 'Actif' : 'Terminé')),
              ],
            ),
            const SizedBox(height: 10),
            Text('Votre commission : ${company['commissionPercent']} %'),
            Text('Réduction client : ${company['discountPercent']} %'),
            const Divider(height: 22),
            Text(
              'Commissions générées : ${total.toStringAsFixed(0)} FCFA',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            Text('$count transaction${count == 1 ? '' : 's'}'),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _loading ? null : () => _showCommissions(company),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Voir mes commissions'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadWithPassword() async {
    if (!mounted || _loading) return;
    final password = await requestWalletPassword(
      context,
      title: 'Accéder à votre espace ambassadeur',
      message: 'Confirmez votre compte pour consulter vos commissions.',
    );
    if (password == null || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await api.get(
        '/api/ambassadeurs/utilisateur/${widget.userId}/commissions',
        walletPassword: password,
      );
      if (response is! List) {
        throw const FormatException('Liste des entreprises invalide.');
      }
      if (mounted) {
        setState(() {
          _companies = response.whereType<Map<String, dynamic>>().toList();
          _loaded = true;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showCommissions(Map<String, dynamic> company) async {
    final password = await requestWalletPassword(
      context,
      title: 'Historique des commissions',
      message: 'Confirmez votre compte pour afficher le détail.',
    );
    if (password == null || !mounted) return;
    setState(() => _loading = true);
    try {
      final response = await api.get(
        '/api/ambassadeurs/utilisateur/${widget.userId}'
        '/commissions/${company['id']}',
        walletPassword: password,
      );
      if (response is! List) {
        throw const FormatException('Historique des commissions invalide.');
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Commissions · ${company['entreprise']}'),
          content: SizedBox(
            width: 420,
            child: response.isEmpty
                ? const Text('Aucune commission enregistrée pour le moment.')
                : ListView(
                    shrinkWrap: true,
                    children: response
                        .whereType<Map<String, dynamic>>()
                        .map(_commissionTile)
                        .toList(),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _commissionTile(Map<String, dynamic> commission) {
    final date = DateTime.tryParse(commission['creeLe']?.toString() ?? '');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(
        backgroundColor: paleYellow,
        child: Icon(Icons.payments_outlined, color: green),
      ),
      title: Text(commission['activite']?.toString() ?? 'Vente'),
      subtitle: Text(
        '${commission['type']} · ${commission['codePromo']}'
        '${date == null ? '' : ' · ${_formatDate(date)}'}',
      ),
      trailing: Text(
        '${commission['montant']} FCFA',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }
}
