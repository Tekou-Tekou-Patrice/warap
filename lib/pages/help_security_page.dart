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
          icon: Icons.person_outline,
          title: 'Créer votre compte et votre profil',
          text:
              'Inscrivez-vous avec votre numéro de téléphone et un mot de passe '
              'personnel. Complétez votre profil avec votre nom, votre métier, '
              'vos compétences, votre ville et une photo afin que les clients '
              'puissent mieux vous trouver.',
        ),
        _HelpSection(
          icon: Icons.search,
          title: 'Trouver un professionnel',
          text:
              'Ouvrez la recherche depuis le menu pour chercher un profil ou '
              'une entreprise par nom, métier, compétences ou ville. Consultez '
              'le profil et ses réalisations avant de prendre contact.',
        ),
        _HelpSection(
          icon: Icons.home_outlined,
          title: 'Accueil et réalisations',
          text:
              'Parcourez les réalisations photo et vidéo dans l’accueil. Appuyez '
              'sur le bouton + pour publier une photo ou une vidéo ; une vidéo '
              'de plus d’une minute est coupée à ses 60 premières secondes.',
        ),
        _HelpSection(
          icon: Icons.work_outline,
          title: 'Besoins, missions et candidatures',
          text:
              'Parcourez les missions, filtrez par métier ou lieu, ouvrez un '
              'besoin et envoyez votre candidature avec un message et un devis. '
              'Si vous publiez un besoin, consultez les réponses reçues, '
              'comparez les profils et sélectionnez le candidat. Vous pouvez '
              'choisir de lui envoyer de l’argent sur son wallet depuis sa '
              'candidature.',
        ),
        _HelpSection(
          icon: Icons.chat_outlined,
          title: 'Messages et échanges',
          text:
              'Utilisez les discussions liées aux produits pour convenir des '
              'détails de livraison ou de retrait. Vérifiez toujours l’identité '
              'de votre interlocuteur et les informations de la transaction.',
        ),
        _HelpSection(
          icon: Icons.storefront_outlined,
          title: 'Boutique et achat de produits',
          text:
              'Ouvrez un produit pour voir sa description, son prix et son '
              'vendeur. Avant le paiement, confirmez dans l’application que '
              'vous avez reçu le produit, puis saisissez le mot de passe de '
              'votre compte. Vous pouvez aussi publier vos propres produits.',
        ),
        _HelpSection(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Portefeuille, dépôts et transferts',
          text:
              'Le solde est masqué par défaut. Appuyez sur l’œil et saisissez '
              'votre mot de passe pour le consulter. Depuis le portefeuille, '
              'vous pouvez déposer, demander un retrait ou envoyer de l’argent '
              'à un utilisateur en recherchant son profil ou son numéro de '
              'téléphone enregistré. Le mot de passe du compte est demandé '
              'pour confirmer les opérations sensibles. Les opérations et leur '
              'état figurent dans l’historique.',
        ),
        _HelpSection(
          icon: Icons.card_membership_outlined,
          title: 'Abonnements',
          text:
              'Consultez les formules disponibles dans la page Abonnement. '
              'Votre mot de passe est demandé avant la confirmation du paiement.',
        ),
        _HelpSection(
          icon: Icons.verified_user_outlined,
          title: 'Paiements dans l’application : sécurité et suivi',
          text:
              'Privilégiez les paiements effectués dans WARAP via le '
              'portefeuille plutôt que les paiements en dehors de l’application. '
              'Vous gardez ainsi une trace dans l’historique et pouvez mieux '
              'suivre vos dépenses. Avant de confirmer, vérifiez le nom ou le '
              'numéro du destinataire ainsi que le montant. Ne partagez jamais '
              'votre mot de passe et ne le saisissez que dans l’application. '
              'Un paiement hors application n’apparaît pas dans votre historique '
              'WARAP.',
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
        backgroundColor: paleYellow,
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
