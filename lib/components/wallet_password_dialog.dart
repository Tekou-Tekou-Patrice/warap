import 'package:flutter/material.dart';

Future<String?> requestWalletPassword(
  BuildContext context, {
  String title = 'Vérification du compte',
  String message = 'Entrez le mot de passe de votre compte pour continuer.',
}) => showDialog<String>(
  context: context,
  builder: (_) => _WalletPasswordDialog(title: title, message: message),
);

class _WalletPasswordDialog extends StatefulWidget {
  const _WalletPasswordDialog({required this.title, required this.message});

  final String title;
  final String message;

  @override
  State<_WalletPasswordDialog> createState() => _WalletPasswordDialogState();
}

class _WalletPasswordDialogState extends State<_WalletPasswordDialog> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.message),
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (value) {
            if (value.isNotEmpty) Navigator.pop(context, value);
          },
          decoration: const InputDecoration(
            labelText: 'Mot de passe du compte',
            prefixIcon: Icon(Icons.lock_outline),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: controller.text.isEmpty
            ? null
            : () => Navigator.pop(context, controller.text),
        child: const Text('Continuer'),
      ),
    ],
  );
}
