import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api.dart';

class WhatsappOtpPage extends StatefulWidget {
  const WhatsappOtpPage.registration({
    required this.telephone,
    required this.password,
    super.key,
  }) : isRegistration = true;

  const WhatsappOtpPage.passwordReset({required this.telephone, super.key})
    : isRegistration = false,
      password = null;

  final String telephone;
  final String? password;
  final bool isRegistration;

  @override
  State<WhatsappOtpPage> createState() => _WhatsappOtpPageState();
}

class _WhatsappOtpPageState extends State<WhatsappOtpPage> {
  final code = TextEditingController();
  final newPassword = TextEditingController();
  final passwordConfirmation = TextEditingController();
  bool loading = false;
  String? error;

  @override
  void dispose() {
    code.dispose();
    newPassword.dispose();
    passwordConfirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.isRegistration ? 'Vérifier WhatsApp' : 'Nouveau mot de passe',
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.chat_outlined, size: 54, color: Color(0xFF168A50)),
          const SizedBox(height: 18),
          Text(
            widget.isRegistration
                ? 'Confirmez votre numéro'
                : 'Réinitialisez votre mot de passe',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            'Saisissez le code à 6 chiffres envoyé sur WhatsApp au ${widget.telephone}.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 26),
          TextField(
            controller: code,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, letterSpacing: 8),
            decoration: const InputDecoration(labelText: 'Code WhatsApp'),
          ),
          if (!widget.isRegistration) ...[
            const SizedBox(height: 8),
            TextField(
              controller: newPassword,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Nouveau mot de passe',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passwordConfirmation,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirmer le mot de passe',
              ),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: loading ? null : _verify,
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    widget.isRegistration
                        ? 'Vérifier et créer mon compte'
                        : 'Changer le mot de passe',
                  ),
          ),
          TextButton(
            onPressed: loading ? null : _resend,
            child: const Text('Renvoyer le code WhatsApp'),
          ),
        ],
      ),
    ),
  );

  Future<void> _verify() async {
    if (code.text.length != 6) {
      setState(() => error = 'Saisissez le code à 6 chiffres.');
      return;
    }
    if (!widget.isRegistration) {
      if (newPassword.text.length < 8) {
        setState(
          () => error = 'Le mot de passe doit contenir au moins 8 caractères.',
        );
        return;
      }
      if (newPassword.text != passwordConfirmation.text) {
        setState(() => error = 'Les mots de passe ne correspondent pas.');
        return;
      }
    }

    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (widget.isRegistration) {
        final result = await api.post('/api/users/registration/verify', {
          'telephone': widget.telephone,
          'code': code.text,
          'motDePasse': widget.password,
        });
        final userId = result is Map ? result['id']?.toString() : null;
        if (userId == null || userId.isEmpty) {
          throw Exception('Le compte n’a pas pu être créé.');
        }
        if (mounted) Navigator.of(context).pop(userId);
      } else {
        await api.post('/api/users/password-reset/verify', {
          'telephone': widget.telephone,
          'code': code.text,
          'newPassword': newPassword.text,
        });
        if (mounted) Navigator.of(context).pop(true);
      }
    } catch (exception) {
      if (mounted) {
        setState(
          () => error = exception.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await api.post(
        widget.isRegistration
            ? '/api/users/registration/request-code'
            : '/api/users/password-reset/request-code',
        {'telephone': widget.telephone},
      );
      if (mounted) {
        setState(() {
          code.clear();
          error = 'Si le numéro est valide, un nouveau code a été envoyé.';
        });
      }
    } catch (exception) {
      if (mounted) {
        setState(
          () => error = exception.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
}
