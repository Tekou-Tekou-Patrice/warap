import 'package:flutter/material.dart';

import '../components/common.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class ApplicationsPage extends StatefulWidget {
  const ApplicationsPage({required this.userId, super.key});
  final String userId;

  @override
  State<ApplicationsPage> createState() => _ApplicationsPageState();
}

class _ApplicationsPageState extends State<ApplicationsPage> {
  late Future<dynamic> applications;

  @override
  void initState() {
    super.initState();
    applications = api.get(
      '/api/candidatures/travailleur/${widget.userId}/resume',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mes candidatures')),
    body: FutureBuilder<dynamic>(
      future: applications,
      builder: (_, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Empty(
            icon: Icons.wifi_off,
            text: 'Impossible de charger vos candidatures.',
          );
        }
        final data = (snapshot.data as List?) ?? [];
        if (data.isEmpty) {
          return const Empty(
            icon: Icons.assignment_outlined,
            text: 'Vous n’avez encore postulé à aucun besoin.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => setState(
            () => applications = api.get(
              '/api/candidatures/travailleur/${widget.userId}/resume',
            ),
          ),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: data.length,
            itemBuilder: (_, index) {
              final item = data[index] as Map<String, dynamic>;
              final status = item['statut']?.toString() ?? 'EN_ATTENTE';
              final accepted = status == 'ACCEPTEE';
              final refused = status == 'REFUSEE';
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        (accepted
                                ? green
                                : refused
                                ? red
                                : orange)
                            .withValues(alpha: .15),
                    child: Icon(
                      accepted
                          ? Icons.check_circle_outline
                          : refused
                          ? Icons.cancel_outlined
                          : Icons.hourglass_empty,
                      color: accepted
                          ? green
                          : refused
                          ? red
                          : orange,
                    ),
                  ),
                  title: Text(
                    item['besoinTitre']?.toString() ?? 'Besoin',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${item['devis'] ?? 'Sans devis'} FCFA\n${item['message'] ?? ''}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  trailing: Chip(label: Text(_label(status))),
                ),
              );
            },
          ),
        );
      },
    ),
  );

  String _label(String status) => switch (status) {
    'ACCEPTEE' => 'Acceptée',
    'REFUSEE' => 'Refusée',
    'RETIREE' => 'Retirée',
    _ => 'En attente',
  };
}
