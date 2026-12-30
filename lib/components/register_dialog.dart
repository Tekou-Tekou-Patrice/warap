import 'package:flutter/material.dart';

import 'phone_country_field.dart';
import '../services/api.dart';
import '../pages/whatsapp_otp_page.dart';

class RegisterDialog extends StatefulWidget {
  const RegisterDialog({required this.onRegistered, super.key});
  final ValueChanged<String> onRegistered;
  @override
  State<RegisterDialog> createState() => _RegisterDialogState();
}

class _RegisterDialogState extends State<RegisterDialog> {
  final phone = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool showPassword = false;
  String countryCode = 'CM';
  String? error;

  @override
  void dispose() {
    phone.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Créer un compte'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Téléphone',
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
        const SizedBox(height: 12),
        TextField(
          controller: password,
          obscureText: !showPassword,
          decoration: InputDecoration(
            labelText: 'Mot de passe',
            suffixIcon: IconButton(
              icon: Icon(
                showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () => setState(() => showPassword = !showPassword),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: loading ? null : () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: loading
            ? null
            : () async {
                if (phone.text.trim().isEmpty || password.text.isEmpty) {
                  setState(() => error = 'Renseignez les deux champs.');
                  return;
                }
                setState(() {
                  loading = true;
                  error = null;
                });
                try {
                  final navigator = Navigator.of(context);
                  final telephone = phoneNumberForApi(phone.text, countryCode);
                  await api.post('/api/users/registration/request-code', {
                    'telephone': telephone,
                  });
                  if (!mounted) return;
                  final id = await navigator.push<String>(
                    MaterialPageRoute<String>(
                      builder: (_) => WhatsappOtpPage.registration(
                        telephone: telephone,
                        password: password.text,
                      ),
                    ),
                  );
                  if (id == null) return;
                  widget.onRegistered(id);
                  if (mounted) navigator.pop();
                } catch (e) {
                  setState(
                    () => error = e.toString().replaceFirst('Exception: ', ''),
                  );
                } finally {
                  if (mounted) setState(() => loading = false);
                }
              },
        child: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('S’inscrire'),
      ),
    ],
  );
}
