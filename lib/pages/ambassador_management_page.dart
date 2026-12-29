import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/wallet_password_dialog.dart';
import '../services/api.dart';

class AmbassadorManagementPage extends StatefulWidget {
  const AmbassadorManagementPage({required this.entrepriseUserId, super.key});

  final String entrepriseUserId;

  @override
  State<AmbassadorManagementPage> createState() =>
      _AmbassadorManagementPageState();
}

class _AmbassadorManagementPageState extends State<AmbassadorManagementPage> {
  final _telephone = TextEditingController();
  final _commission = TextEditingController();
  final _discount = TextEditingController();
  List<Map<String, dynamic>> _ambassadors = [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  @override
  void dispose() {
    _telephone.dispose();
    _commission.dispose();
    _discount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ambassadeurs')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Invitez un membre particulier. Il devra accepter avant que son code promo soit actif pour votre entreprise.',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _telephone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Téléphone du membre',
            prefixIcon: Icon(Icons.phone_outlined),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _commission,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Commission ambassadeur (%)',
            helperText: 'Calculée sur le montant payé après réduction.',
            suffixText: '%',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _discount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Réduction client (%)',
            helperText: 'Ce pourcentage sera lié au code personnel du membre.',
            suffixText: '%',
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _loading ? null : _invite,
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Envoyer une invitation'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _loading ? null : _loadWithPassword,
          icon: const Icon(Icons.refresh),
          label: Text(
            _loaded ? 'Actualiser la liste' : 'Afficher les ambassadeurs',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (_loaded) ...[
          const SizedBox(height: 24),
          Text(
            'Invitations et collaborations (${_ambassadors.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_ambassadors.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Aucun ambassadeur pour le moment.'),
            ),
          ..._ambassadors.map(_ambassadorCard),
        ],
      ],
    ),
  );

  Widget _ambassadorCard(Map<String, dynamic> ambassador) {
    final status = ambassador['statut']?.toString() ?? '';
    final active = status == 'ACCEPTEE';
    final code = ambassador['codePromo']?.toString();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person_outline),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ambassador['nom']?.toString() ??
                        ambassador['telephone']?.toString() ??
                        'Membre WARAP',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (status == 'EN_ATTENTE')
                  const Chip(label: Text('En attente'))
                else if (active)
                  const Chip(label: Text('Actif')),
                if (status == 'REFUSEE') const Chip(label: Text('Refusée')),
                if (status == 'REVOQUEE') const Chip(label: Text('Terminée')),
              ],
            ),
            if (ambassador['telephone'] != null)
              Text(ambassador['telephone'].toString()),
            const SizedBox(height: 8),
            Text('Commission : ${ambassador['commissionPercent']} %'),
            Text('Réduction client : ${ambassador['discountPercent']} %'),
            if (ambassador['totalCommission'] != null) ...[
              const SizedBox(height: 6),
              Text(
                'Commissions versées : '
                '${ambassador['totalCommission']} FCFA '
                '(${ambassador['nombreCommissions'] ?? 0} transaction${ambassador['nombreCommissions'] == 1 ? '' : 's'})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _showCommissions(ambassador),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Voir le détail'),
                ),
              ),
            ],
            if (active && code != null && code.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Code à partager : $code'),
                trailing: IconButton(
                  tooltip: 'Copier le code',
                  icon: const Icon(Icons.copy),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Code promo copié.')),
                      );
                    }
                  },
                ),
              ),
            if (status == 'ACCEPTEE' || status == 'EN_ATTENTE')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _revoke(ambassador['id']?.toString() ?? ''),
                  icon: const Icon(Icons.person_remove_outlined),
                  label: const Text('Terminer'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _invite() async {
    final commission = double.tryParse(_commission.text.trim());
    final discount = double.tryParse(_discount.text.trim());
    if (_telephone.text.trim().isEmpty ||
        commission == null ||
        discount == null ||
        commission < 0 ||
        commission > 100 ||
        discount < 0 ||
        discount >= 100) {
      setState(() {
        _error =
            'Entrez un téléphone, une commission de 0 à 100 % et une réduction inférieure à 100 %.';
      });
      return;
    }

    final password = await requestWalletPassword(
      context,
      title: 'Confirmer l’invitation',
      message: 'Vérifiez votre compte pour définir les conditions financières.',
    );
    if (password == null || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await api.post(
        '/api/ambassadeurs/entreprise/${widget.entrepriseUserId}/invitations',
        {
          'telephone': _telephone.text.trim(),
          'commissionPercent': commission,
          'discountPercent': discount,
        },
        walletPassword: password,
      );
      _telephone.clear();
      await _load(password);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Invitation envoyée.')));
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

  Future<void> _loadWithPassword() async {
    final password = await requestWalletPassword(
      context,
      title: 'Accéder aux ambassadeurs',
      message:
          'Entrez le mot de passe du compte entreprise pour afficher la liste.',
    );
    if (password == null || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _load(password);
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

  Future<void> _load(String password) async {
    final results = await Future.wait<dynamic>([
      api.get(
        '/api/ambassadeurs/entreprise/${widget.entrepriseUserId}',
        walletPassword: password,
      ),
      api.get(
        '/api/ambassadeurs/entreprise/${widget.entrepriseUserId}/commissions',
        walletPassword: password,
      ),
    ]);
    final response = results[0];
    final commissionSummaries = results[1] is List
        ? (results[1] as List).whereType<Map<String, dynamic>>()
        : <Map<String, dynamic>>[];
    final summariesById = {
      for (final summary in commissionSummaries)
        summary['id'].toString(): summary,
    };
    if (!mounted) return;
    setState(() {
      _ambassadors = response is List
          ? response.whereType<Map<String, dynamic>>().map((ambassador) {
              final summary = summariesById[ambassador['id']?.toString()];
            return {...ambassador, ...?summary};
            }).toList()
          : [];
      _loaded = true;
    });
  }

  Future<void> _showCommissions(Map<String, dynamic> ambassador) async {
    final associationId = ambassador['id']?.toString();
    if (associationId == null || associationId.isEmpty) return;
    final password = await requestWalletPassword(
      context,
      title: 'Historique des commissions',
      message: 'Vérifiez votre compte entreprise pour afficher le détail.',
    );
    if (password == null || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await api.get(
        '/api/ambassadeurs/entreprise/${widget.entrepriseUserId}'
        '/commissions/$associationId',
        walletPassword: password,
      );
      if (response is! List) {
        throw const FormatException('Historique des commissions invalide.');
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Commissions · ${ambassador['nom'] ?? 'Ambassadeur'}'),
          content: SizedBox(
            width: 420,
            child: response.isEmpty
                ? const Text('Aucune commission enregistrée pour le moment.')
                : ListView(
                    shrinkWrap: true,
                    children: response
                        .whereType<Map<String, dynamic>>()
                        .map(
                          (commission) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.payments_outlined),
                            title: Text(
                              commission['activite']?.toString() ?? 'Vente',
                            ),
                            subtitle: Text(
                              '${commission['type']} · ${commission['codePromo']}',
                            ),
                            trailing: Text('${commission['montant']} FCFA'),
                          ),
                        )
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

  Future<void> _revoke(String associationId) async {
    if (associationId.isEmpty) return;
    final password = await requestWalletPassword(
      context,
      title: 'Terminer la collaboration',
    );
    if (password == null || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await api.delete(
        '/api/ambassadeurs/entreprise/${widget.entrepriseUserId}/$associationId',
        walletPassword: password,
      );
      await _load(password);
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
}
