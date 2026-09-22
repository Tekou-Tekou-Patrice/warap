import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({required this.userId, super.key});
  final String userId;

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  String type = 'PAR_VIDEO';
  bool loading = false;
  bool enterprise = false;
  Map<String, dynamic>? settings;
  double? walletBalance;
  late Future<dynamic> activeSubscription;

  @override
  void initState() {
    super.initState();
    activeSubscription = api.get(
      '/api/abonnements/utilisateur/${widget.userId}',
    );
    Future.wait([
      api.get('/api/profils/utilisateur/${widget.userId}'),
      api.get('/api/admin/settings'),
      api.get('/api/wallets/${widget.userId}'),
    ]).then((results) {
      final profile = results[0];
      if (mounted) {
        setState(() {
          enterprise = profile is Map && profile['type'] == 'ENTREPRISE';
          settings = results[1] as Map<String, dynamic>;
          final wallet = results[2] as Map<String, dynamic>;
          walletBalance = double.tryParse(wallet['solde']?.toString() ?? '');
          if (enterprise) type = 'MENSUEL';
        });
      }
    });
  }

  double get amount => switch (type) {
    'PAR_VIDEO' =>
      double.tryParse(
            settings?['individualPublicationPrice']?.toString() ?? '',
          ) ??
          500,
    'MENSUEL' =>
      double.tryParse(
            settings?[enterprise
                        ? 'businessMonthlyPrice'
                        : 'individualMonthlyPrice']
                    ?.toString() ??
                '',
          ) ??
          5000,
    _ =>
      double.tryParse(settings?['businessAnnualPrice']?.toString() ?? '') ??
          100000,
  };

  String formatAmount(double value) {
    return '${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match.group(1)} ')} FCFA';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Choisir un abonnement')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        FutureBuilder<dynamic>(
          future: activeSubscription,
          builder: (_, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return const SizedBox.shrink();
            }

            final subscription = _activeSubscription(snapshot.data);
            if (subscription == null) {
              return Card(
                elevation: 0,
                color: orange.withValues(alpha: .10),
                child: const ListTile(
                  leading: Icon(Icons.info_outline, color: orange),
                  title: Text('Aucun abonnement actif'),
                  subtitle: Text(
                    'Choisissez une formule ci-dessous pour publier davantage de vidéos.',
                  ),
                ),
              );
            }

            return Card(
              elevation: 0,
              color: green.withValues(alpha: .12),
              child: ListTile(
                leading: const Icon(
                  Icons.verified_outlined,
                  color: green,
                  size: 30,
                ),
                title: const Text(
                  'Abonnement en cours',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(_subscriptionSummary(subscription)),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        const Text(
          'Autres abonnements',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Choisissez la formule qui correspond à votre utilisation.',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 20),
        if (!enterprise)
          _plan(
            value: 'PAR_VIDEO',
            icon: Icons.video_library_outlined,
            title: 'Par vidéo',
            subtitle: 'Publier une vidéo supplémentaire',
            price: formatAmount(
              double.tryParse(
                    settings?['individualPublicationPrice']?.toString() ?? '',
                  ) ??
                  500,
            ),
          ),
        if (enterprise)
          _plan(
            value: 'ANNUEL',
            icon: Icons.event_available_outlined,
            title: 'Annuel',
            subtitle: 'Abonnement entreprise pour un an',
            price:
                '${formatAmount(double.tryParse(settings?['businessAnnualPrice']?.toString() ?? '') ?? 100000)} / an',
          ),
        _plan(
          value: 'MENSUEL',
          icon: Icons.calendar_month_outlined,
          title: enterprise ? 'Mensuel entreprise' : 'Mensuel particulier',
          subtitle: 'Publier des vidéos pendant un mois',
          price:
              '${formatAmount(double.tryParse(settings?[enterprise ? 'businessMonthlyPrice' : 'individualMonthlyPrice']?.toString() ?? '') ?? 5000)} / mois',
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: loading ? null : submit,
          style: FilledButton.styleFrom(
            backgroundColor: green,
            minimumSize: const Size.fromHeight(52),
          ),
          child: loading
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text('Demander cet abonnement'),
        ),
        const SizedBox(height: 10),
        Text(
          'Montant retiré du wallet : ${amount.toStringAsFixed(0)} FCFA. '
          'Un dépôt confirmé est obligatoire avant l’activation. '
          'Solde actuel : ${walletBalance?.toStringAsFixed(0) ?? '—'} FCFA.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
        if (walletBalance != null && walletBalance! < amount)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Solde insuffisant. Déposez ${(amount - walletBalance!).toStringAsFixed(0)} FCFA avant de continuer.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
          ),
      ],
    ),
  );

  Widget _plan({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
    required String price,
  }) => Card(
    elevation: 0,
    color: type == value ? green.withValues(alpha: .12) : null,
    child: RadioListTile<String>(
      value: value,
      groupValue: type,
      onChanged: loading ? null : (value) => setState(() => type = value!),
      secondary: Icon(icon, color: orange),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('$subtitle\n$price'),
      isThreeLine: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      controlAffinity: ListTileControlAffinity.trailing,
    ),
  );

  Future<void> submit() async {
    if (walletBalance != null && walletBalance! < amount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Solde insuffisant : ${amount.toStringAsFixed(0)} FCFA sont nécessaires.',
          ),
        ),
      );
      return;
    }
    setState(() => loading = true);
    try {
      await api.post('/api/abonnements/demande?userId=${widget.userId}', {
        'type': type,
        'montant': amount,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demande d’abonnement envoyée.')),
        );
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Map<String, dynamic>? _activeSubscription(dynamic value) {
    if (value is Map<String, dynamic>) {
      final status = value['statut']?.toString().toUpperCase();
      if (status == null ||
          status == 'ACTIF' ||
          status == 'ACTIVE' ||
          status == 'EN_COURS') {
        return value;
      }
      return null;
    }

    if (value is List) {
      for (final item in value) {
        if (item is Map<String, dynamic>) {
          final status = item['statut']?.toString().toUpperCase();
          if (status == null ||
              status == 'ACTIF' ||
              status == 'ACTIVE' ||
              status == 'EN_COURS') {
            return item;
          }
        }
      }
    }
    return null;
  }

  String _subscriptionSummary(Map<String, dynamic> subscription) {
    final type = subscription['type']?.toString() ?? 'Abonnement';
    final end =
        subscription['dateFin'] ??
        subscription['fin'] ??
        subscription['expiresAt'];
    final status = subscription['statut']?.toString();
    final details = <String>[type];
    if (end != null && end.toString().isNotEmpty) {
      details.add('jusqu’au ${end.toString()}');
    }
    if (status != null && status.isNotEmpty) {
      details.add(status);
    }
    return details.join(' · ');
  }
}
