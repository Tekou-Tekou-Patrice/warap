import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';

class NeedDetailPage extends StatefulWidget {
  const NeedDetailPage({required this.data, required this.userId, super.key});
  final Map<String, dynamic> data;
  final String userId;
  @override
  State<NeedDetailPage> createState() => _NeedDetailPageState();
}

class _NeedDetailPageState extends State<NeedDetailPage> {
  final quote = TextEditingController();
  final message = TextEditingController();
  bool loading = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Détail du besoin')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Chip(label: Text(widget.data['metier']?.toString() ?? 'Service')),
        Text(
          widget.data['titre']?.toString() ?? 'Besoin',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        _requester(),
        const SizedBox(height: 12),
        Text(
          widget.data['description']?.toString() ?? '',
          style: const TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 18),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.location_on_outlined, color: orange),
          title: Text(widget.data['ville']?.toString() ?? 'Ville non précisée'),
          subtitle: Text(widget.data['quartier']?.toString() ?? ''),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.payments_outlined, color: orange),
          title: Text(
            widget.data['budget'] == null
                ? 'Budget à définir'
                : '${widget.data['budget']} FCFA',
          ),
        ),
        const Divider(height: 30),
        const Text(
          'Proposer mes services pour cette mission',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: quote,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Votre devis FCFA'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: message,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Votre message'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: loading ? null : _apply,
          style: FilledButton.styleFrom(
            backgroundColor: green,
            minimumSize: const Size.fromHeight(52),
          ),
          child: loading
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text('Envoyer ma candidature'),
        ),
      ],
    ),
  );

  Widget _requester() {
    final photo = widget.data['demandeurPhotoUrl']?.toString();
    final hasPhoto = photo != null && photo.isNotEmpty && photo != 'null';
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: paleYellow,
          backgroundImage: hasPhoto
              ? NetworkImage(api.resolveMediaUrl(photo))
              : null,
          child: hasPhoto ? null : const Icon(Icons.person, color: orange),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Publié par',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            Text(
              widget.data['demandeurNom']?.toString() ??
                  widget.data['userTelephone']?.toString() ??
                  'Demandeur',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _apply() async {
    final id = widget.data['id'];
    if (id == null ||
        quote.text.trim().isEmpty ||
        message.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Renseignez le devis et le message.')),
      );
      return;
    }
    setState(() => loading = true);
    try {
      await api.post(
        '/api/candidatures?besoinId=$id&travailleurId=${widget.userId}',
        {
          'devis': double.tryParse(quote.text.trim()),
          'message': message.text.trim(),
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Candidature envoyée.')));
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
}
