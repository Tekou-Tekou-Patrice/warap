import 'package:flutter/material.dart';

import '../components/wallet_password_dialog.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({required this.userId, super.key});

  final String userId;

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  late Future<List<Map<String, dynamic>>> _events = _loadEvents();

  Future<List<Map<String, dynamic>>> _loadEvents() async {
    final response = await api.get('/api/evenements');
    if (response is! List) {
      throw const FormatException('Liste des formations invalide.');
    }
    return response.whereType<Map<String, dynamic>>().toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Formations et séminaires')),
    body: RefreshIndicator(
      onRefresh: () async => setState(() {
        _events = _loadEvents();
      }),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _events,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ListView(
              children: [
                const SizedBox(height: 100),
                Center(
                  child: Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                  ),
                ),
                Center(
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      _events = _loadEvents();
                    }),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ),
              ],
            );
          }
          final events = snapshot.data ?? [];
          if (events.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 140),
                Icon(Icons.event_busy_outlined, size: 54, color: Colors.grey),
                SizedBox(height: 12),
                Center(child: Text('Aucune formation ou séminaire ouvert.')),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: events.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) => _eventCard(events[index]),
          );
        },
      ),
    ),
  );

  Widget _eventCard(Map<String, dynamic> event) {
    final date = DateTime.tryParse(event['dateDebut']?.toString() ?? '');
    final paid = (event['prix'] as num?)?.toDouble() ?? 0;
    final capacity = event['capacite'] as int?;
    final registered = (event['nombreInscriptions'] as num?)?.toInt() ?? 0;
    final place = capacity == null ? null : '$registered / $capacity inscrits';
    return Card(
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _register(event),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Chip(
                    avatar: Icon(
                      event['type'] == 'FORMATION'
                          ? Icons.school_outlined
                          : Icons.groups_outlined,
                      size: 18,
                    ),
                    label: Text(
                      event['type'] == 'FORMATION' ? 'Formation' : 'Séminaire',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  const Spacer(),
                  Text(
                    paid <= 0 ? 'Gratuit' : '${paid.toStringAsFixed(0)} FCFA',
                    style: const TextStyle(
                      color: green,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Text(
                event['titre']?.toString() ?? 'Activité',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text('Organisé par ${event['entreprise'] ?? 'Une entreprise'}'),
              if (date != null)
                _detail(Icons.calendar_month_outlined, _formatDate(date)),
              _detail(
                event['mode'] == 'EN_LIGNE'
                    ? Icons.videocam_outlined
                    : Icons.location_on_outlined,
                event['mode'] == 'EN_LIGNE'
                    ? 'En ligne'
                    : event['lieu']?.toString() ?? 'Lieu à confirmer',
              ),
              if (place != null) _detail(Icons.people_outline, place),
              const SizedBox(height: 6),
              Text(
                event['description']?.toString() ?? '',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _register(event),
                  child: const Text('Voir et s’inscrire'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Row(
      children: [
        Icon(icon, size: 17, color: orange),
        const SizedBox(width: 6),
        Expanded(child: Text(text)),
      ],
    ),
  );

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} à $hour:$minute';
  }

  Future<void> _register(Map<String, dynamic> event) async {
    final registered = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _EventRegistrationSheet(userId: widget.userId, event: event),
    );
    if (registered == true && mounted) {
      setState(() {
        _events = _loadEvents();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Inscription confirmée.')));
    }
  }
}

class _EventRegistrationSheet extends StatefulWidget {
  const _EventRegistrationSheet({required this.userId, required this.event});

  final String userId;
  final Map<String, dynamic> event;

  @override
  State<_EventRegistrationSheet> createState() =>
      _EventRegistrationSheetState();
}

class _EventRegistrationSheetState extends State<_EventRegistrationSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _promo = TextEditingController();
  Map<String, dynamic>? _quote;
  String? _error;
  bool _loading = false;
  bool _checkingCode = false;

  double get _price => (widget.event['prix'] as num?)?.toDouble() ?? 0;
  double get _amountDue =>
      (_quote?['montantAPayer'] as num?)?.toDouble() ?? _price;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _promo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.event['titre']?.toString() ?? 'Inscription',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              _price <= 0
                  ? 'Participation gratuite'
                  : 'Tarif : ${_price.toStringAsFixed(0)} FCFA',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nom complet *',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Téléphone *',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'E-mail (facultatif)',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _promo,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() {
                _quote = null;
                _error = null;
              }),
              decoration: const InputDecoration(
                labelText: 'Code promo (facultatif)',
                prefixIcon: Icon(Icons.card_giftcard_outlined),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _loading || _checkingCode ? null : _checkPromo,
                child: _checkingCode
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Vérifier le code'),
              ),
            ),
            if (_quote != null) ...[
              Text('Prix initial : ${_quote!['montantInitial']} FCFA'),
              Text('Réduction : ${_quote!['reduction']} FCFA'),
              Text(
                'À payer : ${_quote!['montantAPayer']} FCFA',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: red)),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading || _checkingCode ? null : _submit,
                child: _loading
                    ? const CircularProgressIndicator()
                    : Text(
                        _amountDue <= 0
                            ? 'Confirmer mon inscription'
                            : 'Payer ${_amountDue.toStringAsFixed(0)} FCFA',
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _checkPromo() async {
    if (_promo.text.trim().isEmpty) {
      setState(() => _error = 'Saisissez un code promo.');
      return;
    }
    setState(() {
      _checkingCode = true;
      _error = null;
    });
    try {
      final response = await api.post(
        '/api/evenements/${widget.event['id']}/devis',
        {'codePromo': _promo.text.trim()},
      );
      if (response is! Map<String, dynamic>) {
        throw const FormatException('Réponse de prix invalide.');
      }
      if (mounted) setState(() => _quote = response);
    } catch (error) {
      if (mounted) {
        setState(() {
          _quote = null;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _checkingCode = false);
    }
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      setState(() => _error = 'Remplissez votre nom et votre téléphone.');
      return;
    }
    if (_promo.text.trim().isNotEmpty && _quote == null) {
      setState(() => _error = 'Vérifiez le code promo avant de continuer.');
      return;
    }

    String? password;
    if (_amountDue > 0) {
      password = await requestWalletPassword(
        context,
        title: 'Confirmer le paiement',
        message: 'Le montant sera débité de votre portefeuille WARAP.',
      );
      if (password == null || !mounted) return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await api.post(
        '/api/evenements/${widget.event['id']}/inscriptions'
        '?userId=${widget.userId}',
        {
          'nom': _name.text.trim(),
          'telephone': _phone.text.trim(),
          'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
          'codePromo': _promo.text.trim().isEmpty ? null : _promo.text.trim(),
          'montantAttendu': _amountDue,
        },
        walletPassword: password,
      );
      if (mounted) Navigator.pop(context, true);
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
