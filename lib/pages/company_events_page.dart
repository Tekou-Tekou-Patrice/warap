import 'package:flutter/material.dart';

import '../components/wallet_password_dialog.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class CompanyEventsPage extends StatefulWidget {
  const CompanyEventsPage({required this.companyUserId, super.key});

  final String companyUserId;

  @override
  State<CompanyEventsPage> createState() => _CompanyEventsPageState();
}

class _CompanyEventsPageState extends State<CompanyEventsPage> {
  late Future<List<Map<String, dynamic>>> _events = _loadEvents();
  bool _working = false;
  String? _error;

  Future<List<Map<String, dynamic>>> _loadEvents() async {
    final response = await api.get(
      '/api/evenements/entreprise/${widget.companyUserId}',
    );
    if (response is! List) {
      throw const FormatException('Liste des activités invalide.');
    }
    return response.whereType<Map<String, dynamic>>().toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mes formations et séminaires')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _working ? null : _create,
      icon: const Icon(Icons.add),
      label: const Text('Créer'),
    ),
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
              padding: const EdgeInsets.all(24),
              children: const [
                SizedBox(height: 90),
                Icon(Icons.event_note_outlined, size: 54, color: green),
                SizedBox(height: 12),
                Center(
                  child: Text(
                    'Vous n’avez pas encore créé de formation ou de séminaire.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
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
    final capacity = (event['capacite'] as num?)?.toInt();
    final count = (event['nombreInscriptions'] as num?)?.toInt() ?? 0;
    final open = event['statut'] == 'OUVERT';
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    event['titre']?.toString() ?? 'Activité',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Chip(label: Text(open ? 'Inscriptions ouvertes' : 'Fermées')),
              ],
            ),
            Text(
              event['type'] == 'FORMATION' ? 'Formation' : 'Séminaire',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            if (date != null)
              _detail(Icons.calendar_month_outlined, _formatDate(date)),
            _detail(
              Icons.payments_outlined,
              (event['prix'] as num?)?.toDouble() == 0
                  ? 'Gratuit'
                  : '${event['prix']} FCFA',
            ),
            _detail(
              Icons.people_outline,
              capacity == null
                  ? '$count inscrits'
                  : '$count / $capacity places',
            ),
            const SizedBox(height: 8),
            Text(
              event['description']?.toString() ?? '',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _working ? null : () => _showRegistrations(event),
                  icon: const Icon(Icons.people_outline),
                  label: const Text('Participants'),
                ),
                if (open)
                  TextButton.icon(
                    onPressed: _working
                        ? null
                        : () => _closeRegistrations(event),
                    icon: const Icon(Icons.event_busy_outlined),
                    label: const Text('Fermer'),
                  ),
              ],
            ),
          ],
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
        Text(text),
      ],
    ),
  );

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year} '
        'à ${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _create() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CreateEventSheet(companyUserId: widget.companyUserId),
    );
    if (created == true && mounted) {
      setState(() {
        _events = _loadEvents();
      });
    }
  }

  Future<void> _showRegistrations(Map<String, dynamic> event) async {
    final password = await requestWalletPassword(
      context,
      title: 'Afficher les participants',
      message:
          'Vérifiez le compte de votre entreprise pour accéder à la liste.',
    );
    if (password == null || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final response = await api.get(
        '/api/evenements/${event['id']}/inscriptions'
        '?userId=${widget.companyUserId}',
        walletPassword: password,
      );
      if (response is! List) {
        throw const FormatException('Liste des participants invalide.');
      }
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('Participants · ${event['titre']}'),
            content: SizedBox(
              width: 420,
              child: response.isEmpty
                  ? const Text('Aucune inscription pour le moment.')
                  : ListView(
                      shrinkWrap: true,
                      children: response
                          .whereType<Map<String, dynamic>>()
                          .map(
                            (person) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const CircleAvatar(
                                child: Icon(Icons.person_outline),
                              ),
                              title: Text(person['nom']?.toString() ?? ''),
                              subtitle: Text(
                                [
                                  person['telephone'],
                                  person['email'],
                                ].where((item) => item != null).join(' · '),
                              ),
                              trailing: Text(
                                '${person['montantPaye'] ?? 0} FCFA',
                              ),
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
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_error!)));
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _closeRegistrations(Map<String, dynamic> event) async {
    final password = await requestWalletPassword(
      context,
      title: 'Fermer les inscriptions',
      message: 'Les participants ne pourront plus s’inscrire.',
    );
    if (password == null || !mounted) return;
    setState(() => _working = true);
    try {
      await api.put(
        '/api/evenements/${event['id']}/statut?userId=${widget.companyUserId}',
        {'statut': 'FERME'},
        walletPassword: password,
      );
      if (mounted) {
        setState(() {
          _events = _loadEvents();
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }
}

class _CreateEventSheet extends StatefulWidget {
  const _CreateEventSheet({required this.companyUserId});

  final String companyUserId;

  @override
  State<_CreateEventSheet> createState() => _CreateEventSheetState();
}

class _CreateEventSheetState extends State<_CreateEventSheet> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController(text: '0');
  final _capacity = TextEditingController();
  final _place = TextEditingController();
  String _type = 'FORMATION';
  String _mode = 'PRESENTIEL';
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _capacity.dispose();
    _place.dispose();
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
              'Créer une activité',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'FORMATION',
                  icon: Icon(Icons.school_outlined),
                  label: Text('Formation'),
                ),
                ButtonSegment(
                  value: 'SEMINAIRE',
                  icon: Icon(Icons.groups_outlined),
                  label: Text('Séminaire'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: _loading
                  ? null
                  : (value) => setState(() => _type = value.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Titre *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description *'),
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'PRESENTIEL', label: Text('Présentiel')),
                ButtonSegment(value: 'EN_LIGNE', label: Text('En ligne')),
              ],
              selected: {_mode},
              onSelectionChanged: _loading
                  ? null
                  : (value) => setState(() => _mode = value.first),
            ),
            if (_mode == 'PRESENTIEL') ...[
              const SizedBox(height: 10),
              TextField(
                controller: _place,
                decoration: const InputDecoration(labelText: 'Lieu *'),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _loading ? null : _chooseDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                '${_date.day.toString().padLeft(2, '0')}/'
                '${_date.month.toString().padLeft(2, '0')}/${_date.year}'
                ' · ${_time.format(context)}',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Prix FCFA',
                      helperText: '0 = gratuit',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _capacity,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Places max.',
                      helperText: 'Facultatif',
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: red)),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const CircularProgressIndicator()
                    : const Text('Publier'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: _time);
    if (!mounted) return;
    setState(() {
      _date = date;
      if (time != null) _time = time;
    });
  }

  Future<void> _submit() async {
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    final capacity = _capacity.text.trim().isEmpty
        ? null
        : int.tryParse(_capacity.text.trim());
    if (_title.text.trim().isEmpty ||
        _description.text.trim().isEmpty ||
        price == null ||
        price < 0 ||
        (_mode == 'PRESENTIEL' && _place.text.trim().isEmpty) ||
        (_capacity.text.trim().isNotEmpty &&
            (capacity == null || capacity < 1))) {
      setState(() {
        _error =
            'Vérifiez le titre, la description, le prix, le lieu et la capacité.';
      });
      return;
    }
    final start = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    if (!start.isAfter(DateTime.now())) {
      setState(() => _error = 'Choisissez une date et une heure futures.');
      return;
    }

    final password = await requestWalletPassword(
      context,
      title: 'Publier l’activité',
      message: 'Vérifiez le compte de votre entreprise pour publier.',
    );
    if (password == null || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await api.post('/api/evenements?userId=${widget.companyUserId}', {
        'type': _type,
        'titre': _title.text.trim(),
        'description': _description.text.trim(),
        'dateDebut': start.toIso8601String(),
        'lieu': _mode == 'PRESENTIEL' ? _place.text.trim() : null,
        'mode': _mode,
        'prix': price,
        'capacite': capacity,
      }, walletPassword: password);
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
