import 'package:flutter/material.dart';

import '../components/common.dart';
import '../components/wallet_password_dialog.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import 'ambassador_space_page.dart';

class AmbassadorProposalsPage extends StatefulWidget {
  const AmbassadorProposalsPage({required this.userId, super.key});

  final String userId;

  @override
  State<AmbassadorProposalsPage> createState() =>
      _AmbassadorProposalsPageState();
}

class _AmbassadorProposalsPageState extends State<AmbassadorProposalsPage> {
  late Future<List<Map<String, dynamic>>> _proposals = _load();
  final Set<String> _responding = {};

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await api.get(
      '/api/ambassadeurs/utilisateur/${widget.userId}',
    );
    if (response is! List) {
      throw const FormatException('Liste des propositions invalide.');
    }
    return response.whereType<Map<String, dynamic>>().toList();
  }

  void _refresh() {
    setState(() => _proposals = _load());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Propositions ambassadeur')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _proposals,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                  ),
                  TextButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          );
        }
        final proposals = snapshot.data ?? [];
        if (proposals.isEmpty) {
          return const Empty(
            icon: Icons.campaign_outlined,
            text: 'Vous n’avez pas encore reçu de proposition d’ambassadeur.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              const Text(
                'Consultez les propositions des entreprises et acceptez celles qui vous intéressent.',
              ),
              const SizedBox(height: 12),
              ...proposals.map(_proposalCard),
            ],
          ),
        );
      },
    ),
  );

  Widget _proposalCard(Map<String, dynamic> proposal) {
    final id = proposal['id']?.toString() ?? '';
    final pending = proposal['statut'] == 'EN_ATTENTE';
    final company = proposal['entreprise']?.toString().trim();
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
                    company == null || company.isEmpty
                        ? 'Entreprise WARAP'
                        : company,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Chip(
                  label: Text(pending ? 'En attente' : 'Acceptée'),
                  backgroundColor: pending ? paleYellow : null,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Votre commission : ${proposal['commissionPercent']} %'),
            Text(
              'Réduction proposée au client : ${proposal['discountPercent']} %',
            ),
            if (pending) ...[
              const SizedBox(height: 10),
              const Text(
                'Pour valider cette proposition, appuyez sur « Accepter » puis confirmez votre mot de passe.',
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _responding.contains(id)
                          ? null
                          : () => _respond(proposal, accept: false),
                      child: const Text('Refuser'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _responding.contains(id)
                          ? null
                          : () => _respond(proposal, accept: true),
                      child: const Text('Accepter'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AmbassadorSpacePage(userId: widget.userId),
                  ),
                ),
                icon: const Icon(Icons.insights_outlined),
                label: const Text('Voir mon espace ambassadeur'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _respond(
    Map<String, dynamic> proposal, {
    required bool accept,
  }) async {
    final id = proposal['id']?.toString();
    if (id == null || id.isEmpty || _responding.contains(id)) return;
    final company = proposal['entreprise']?.toString() ?? 'cette entreprise';
    final password = await requestWalletPassword(
      context,
      title: accept ? 'Accepter la proposition' : 'Refuser la proposition',
      message: 'Confirmez votre identité pour répondre à $company.',
    );
    if (password == null || !mounted) return;
    setState(() => _responding.add(id));
    try {
      await api.put('/api/ambassadeurs/$id/reponse', {
        'userId': widget.userId,
        'accepter': accept,
      }, walletPassword: password);
      if (!mounted) return;
      setState(() => _proposals = _load());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept ? 'Proposition acceptée.' : 'Proposition refusée.',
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
    } finally {
      if (mounted) setState(() => _responding.remove(id));
    }
  }
}
