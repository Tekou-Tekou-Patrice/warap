import 'package:flutter/material.dart';

import '../components/phone_country_field.dart';
import '../services/api.dart';
import 'whatsapp_otp_page.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final phone = TextEditingController();
  String countryCode = 'CM';
  bool loading = false;
  bool codeSent = false;
  bool completed = false;
  String? error;
  String? telephone;

  @override
  void dispose() {
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mot de passe oublié')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (completed) ...[
            const Icon(
              Icons.check_circle_outline,
              size: 56,
              color: Color(0xFF168A50),
            ),
            const SizedBox(height: 18),
            const Text(
              'Mot de passe modifié',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            const Text(
              'Vous pouvez maintenant vous connecter avec votre nouveau mot de passe.',
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Retour à la connexion'),
            ),
          ] else if (!codeSent) ...[
            const Text(
              'Récupérer mon compte',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            const Text(
              'Nous enverrons un code de récupération au numéro WhatsApp associé au compte.',
            ),
            const SizedBox(height: 24),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Numéro de téléphone',
                prefixIcon: PhoneCountrySelector(
                  selectedCountryCode: countryCode,
                  onChanged: (country) =>
                      setState(() => countryCode = country.code),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 140,
                  minHeight: 48,
                ),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: loading ? null : _requestCode,
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Recevoir un code WhatsApp'),
            ),
          ] else ...[
            const Icon(
              Icons.mark_email_read_outlined,
              size: 54,
              color: Color(0xFF168A50),
            ),
            const SizedBox(height: 18),
            const Text(
              'Vérifiez votre WhatsApp',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            const Text(
              'Si ce numéro correspond à un compte WARAP, un code a été envoyé. Il expire dans 5 minutes.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: loading ? null : _enterCode,
              child: const Text('Saisir le code reçu'),
            ),
            TextButton(
              onPressed: loading
                  ? null
                  : () => setState(() => codeSent = false),
              child: const Text('Changer de numéro'),
            ),
          ],
        ],
      ),
    ),
  );

  Future<void> _requestCode() async {
    if (phone.text.trim().isEmpty) {
      setState(() => error = 'Saisissez votre numéro de téléphone.');
      return;
    }
    final normalizedPhone = phoneNumberForApi(phone.text, countryCode);
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await api.post('/api/users/password-reset/request-code', {
        'telephone': normalizedPhone,
      });
      if (mounted) {
        setState(() {
          telephone = normalizedPhone;
          codeSent = true;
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

  Future<void> _enterCode() async {
    final normalizedPhone = telephone;
    if (normalizedPhone == null) return;
    final completedReset = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            WhatsappOtpPage.passwordReset(telephone: normalizedPhone),
      ),
    );
    if (mounted && completedReset == true) {
      setState(() => completed = true);
    }
  }
}
