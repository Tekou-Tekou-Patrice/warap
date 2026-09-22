import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HelpSecurityPage extends StatelessWidget {
  const HelpSecurityPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Aide et sécurité')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        _HelpSection(
          icon: Icons.explore_outlined,
          title: 'Comment utiliser KwataJob ?',
          text:
              'Accueil affiche les réalisations photo et vidéo. Faites glisser '
              'verticalement pour découvrir les publications.',
        ),
        _HelpSection(
          icon: Icons.add_circle_outline,
          title: 'Publier',
          text:
              'Utilisez le bouton + au centre de la barre de navigation pour '
              'publier une réalisation avec une photo ou une vidéo.',
        ),
        _HelpSection(
          icon: Icons.work_outline,
          title: 'Besoins et candidatures',
          text:
              'Consultez les besoins disponibles, ouvrez un besoin et envoyez '
              'votre candidature avec votre message et votre devis.',
        ),
        _HelpSection(
          icon: Icons.storefront_outlined,
          title: 'Produits et achats',
          text:
              'La boutique permet de publier des produits et d’acheter avec '
              'le solde disponible dans votre wallet.',
        ),
        _HelpSection(
          icon: Icons.lock_outline,
          title: 'Sécurité',
          text:
              'Ne partagez jamais votre mot de passe. Vérifiez les informations '
              'avant un paiement et contactez uniquement les personnes de confiance.',
        ),
        _HelpSection(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Wallet',
          text:
              'Le dépôt affiché dans cette version est une simulation. Vérifiez '
              'toujours le montant et le destinataire avant toute opération.',
        ),
      ],
    ),
  );
}

class _HelpSection extends StatelessWidget {
  const _HelpSection({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      contentPadding: const EdgeInsets.all(14),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFFFE9D6),
        child: Icon(icon, color: orange),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(text),
      ),
    ),
  );
}
