import 'package:flutter/material.dart';

import '../components/common.dart';
import '../components/wallet_transfer_dialog.dart';
import 'author_profile_page.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class ResponsesPage extends StatefulWidget {
  const ResponsesPage({required this.userId, super.key});
  final String userId;
  @override
  State<ResponsesPage> createState() => _ResponsesPageState();
}

class _ResponsesPageState extends State<ResponsesPage> {
  late Future<List<Map<String, dynamic>>> responses;

  @override
  void initState() {
    super.initState();
    responses = loadResponses();
  }

  Future<List<Map<String, dynamic>>> loadResponses() async {
    final needs =
        (await api.get('/api/besoins/utilisateur/${widget.userId}') as List?) ??
        [];
    final result = <Map<String, dynamic>>[];
    for (final item in needs) {
      final need = item as Map<String, dynamic>;
      final needId = need['id'];
      if (needId == null) continue;
      final applications =
          (await api.get('/api/candidatures/besoin/$needId') as List?) ?? [];
      for (final application in applications) {
        result.add({
          'need': need,
          'application': application as Map<String, dynamic>,
          'senderId': widget.userId,
        });
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Réponses reçues')),
    body: Column(
      children: [
        const PaymentSafetyNotice(),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: responses,
            builder: (_, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Empty(
                  icon: Icons.wifi_off,
                  text: 'Impossible de charger les réponses.',
                );
              }
              final data = snapshot.data ?? [];
              if (data.isEmpty) {
                return const Empty(
                  icon: Icons.mark_email_unread_outlined,
                  text: 'Aucune candidature reçue pour vos besoins.',
                );
              }
              return RefreshIndicator(
                onRefresh: () async =>
                    setState(() => responses = loadResponses()),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: data.length,
                  itemBuilder: (_, index) => ResponseCard(item: data[index]),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

class ResponseCard extends StatelessWidget {
  const ResponseCard({required this.item, super.key});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final need = item['need'] as Map<String, dynamic>;
    final application = item['application'] as Map<String, dynamic>;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: paleYellow,
                  child: Icon(Icons.person, color: orange),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    application['travailleurTelephone']?.toString() ??
                        'Un travailleur',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Chip(
                  label: Text(
                    application['statut']?.toString() ?? 'EN_ATTENTE',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              need['titre']?.toString() ?? 'Votre besoin',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(application['message']?.toString() ?? ''),
            const SizedBox(height: 8),
            Text(
              'Devis : ${application['devis'] ?? 'Non précisé'} FCFA',
              style: const TextStyle(color: green, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: application['travailleurId'] == null
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AuthorProfilePage(
                              userId: application['travailleurId'].toString(),
                              name:
                                  application['travailleurTelephone']
                                      ?.toString() ??
                                  'Travailleur',
                            ),
                          ),
                        ),
                  child: const Text('Voir le profil'),
                ),
                FilledButton(
                  onPressed:
                      application['id'] == null ||
                          application['statut'] == 'ACCEPTEE'
                      ? null
                      : () => _accept(context),
                  child: const Text('Sélectionner'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      application['travailleurId'] == null ||
                          item['senderId'] == null
                      ? null
                      : () => showDialog<bool>(
                          context: context,
                          builder: (_) => WalletTransferDialog(
                            senderId: item['senderId'].toString(),
                            initialRecipient: {
                              'userId': application['travailleurId'],
                              'nom':
                                  application['travailleurNom'] ??
                                  application['profilNom'],
                              'telephone': application['travailleurTelephone'],
                            },
                            initialAmount: application['devis']?.toString(),
                            description:
                                'Paiement pour la mission « ${need['titre'] ?? 'Mission'} »',
                          ),
                        ),
                  icon: const Icon(Icons.send_outlined),
                  label: const Text('Envoyer sur son wallet'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _accept(BuildContext context) async {
    final application = item['application'] as Map<String, dynamic>;
    try {
      await api.put(
        '/api/candidatures/${application['id']}/statut?statut=ACCEPTEE',
        {},
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Candidature sélectionnée.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}
