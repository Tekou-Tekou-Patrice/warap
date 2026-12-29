import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

enum ConnectionIssue { none, noInternet, serverUnavailable }

String connectionIssueMessage(ConnectionIssue issue) => switch (issue) {
  ConnectionIssue.noInternet =>
    'Vous n’avez pas de connexion Internet. Les dernières données enregistrées sont affichées si elles sont disponibles.',
  ConnectionIssue.serverUnavailable =>
    'Une erreur est survenue. Le serveur est inaccessible. Veuillez réessayer plus tard.',
  ConnectionIssue.none => '',
};

class ConnectionStatusBanner extends StatelessWidget {
  const ConnectionStatusBanner({required this.issue, super.key});

  final ValueListenable<ConnectionIssue> issue;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ConnectionIssue>(
    valueListenable: issue,
    builder: (context, value, _) {
      if (value == ConnectionIssue.none) return const SizedBox.shrink();

      final offline = value == ConnectionIssue.noInternet;
      final color = offline ? Colors.deepOrange : Colors.red.shade700;
      return Material(
        color: color,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(
                  offline ? Icons.wifi_off : Icons.cloud_off_outlined,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    connectionIssueMessage(value),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
