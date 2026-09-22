import 'package:flutter/material.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class ContactPage extends StatefulWidget {
  const ContactPage({super.key});
  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  final name = TextEditingController();
  final email = TextEditingController();
  final message = TextEditingController();
  bool loading = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nous contacter')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Laissez-nous un message',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Nom'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: email,
          decoration: const InputDecoration(labelText: 'Email (facultatif)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: message,
          maxLines: 6,
          decoration: const InputDecoration(labelText: 'Votre message'),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: loading ? null : submit,
          style: FilledButton.styleFrom(backgroundColor: green),
          child: loading
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text('Envoyer'),
        ),
      ],
    ),
  );

  Future<void> submit() async {
    if (message.text.trim().isEmpty) return;
    setState(() => loading = true);
    try {
      await api.post('/api/contact', {
        'nom': name.text.trim(),
        'email': email.text.trim(),
        'message': message.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message envoyé. Merci !')),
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
}
