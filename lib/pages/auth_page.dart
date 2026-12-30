import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../components/phone_country_field.dart';
import '../services/api.dart';
import '../services/connection_status.dart';
import '../services/push_notifications.dart';
import '../theme/app_theme.dart';
import 'forgot_password_page.dart';
import 'whatsapp_otp_page.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({required this.onAuthenticated, super.key});
  final Future<void> Function(String userId, bool isRegistration)
  onAuthenticated;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool login = true;
  bool loading = false;
  bool showPassword = false;
  bool showConfirmation = false;
  String countryCode = 'CM';
  String? error;
  final phone = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();

  @override
  void dispose() {
    phone.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 42, 24, 24),
        children: [
          Image.asset(
            'assets/images/icon.png',
            width: 88,
            height: 88,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 12),
          const Text(
            'WARAP',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: green,
            ),
          ),
          const Text(
            'Les talents près de chez vous',
            textAlign: TextAlign.center,
            style: TextStyle(color: ink),
          ),
          const SizedBox(height: 36),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [_tab('Connexion', login), _tab('Inscription', !login)],
            ),
          ),
          const SizedBox(height: 26),
          Text(
            login ? 'Bienvenue !' : 'Créer mon compte',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            login
                ? 'Connectez-vous pour retrouver vos opportunités.'
                : 'Commencez par votre numéro de téléphone.',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 22),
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
          const SizedBox(height: 14),
          TextField(
            controller: password,
            obscureText: !showPassword,
            decoration: InputDecoration(
              labelText: 'Mot de passe',
              prefixIcon: Icon(Icons.lock_outline),
              suffixIcon: _passwordVisibilityButton(0),
            ),
            onTap: () => setState(() {}),
          ),
          if (login)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: loading
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ForgotPasswordPage(),
                        ),
                      ),
                child: const Text('Mot de passe oublié ?'),
              ),
            ),
          if (!login) ...[
            const SizedBox(height: 14),
            TextField(
              controller: confirmation,
              obscureText: !showConfirmation,
              decoration: InputDecoration(
                labelText: 'Confirmer le mot de passe',
                prefixIcon: Icon(Icons.lock_reset_outlined),
                suffixIcon: _passwordVisibilityButton(1),
              ),
            ),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(error!, style: const TextStyle(color: red)),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: loading ? null : submit,
            style: FilledButton.styleFrom(
              backgroundColor: green,
              minimumSize: const Size.fromHeight(54),
            ),
            child: loading
                ? const CircularProgressIndicator(color: Colors.white)
                : Text(login ? 'Se connecter' : 'Créer mon compte'),
          ),
          const SizedBox(height: 18),
          TextButton(
            onPressed: loading
                ? null
                : () => setState(() {
                    login = !login;
                    error = null;
                  }),
            child: Text(
              login
                  ? 'Pas encore de compte ? Inscrivez-vous'
                  : 'J’ai déjà un compte',
            ),
          ),
        ],
      ),
    ),
  );

  Widget _tab(String label, bool active) => Expanded(
    child: GestureDetector(
      onTap: () => setState(() => login = label == 'Connexion'),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? green : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : ink,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ),
  );

  Widget _passwordVisibilityButton(int field) => IconButton(
    icon: Icon(
      (field == 0 ? showPassword : showConfirmation)
          ? Icons.visibility_off_outlined
          : Icons.visibility_outlined,
    ),
    onPressed: () => setState(() {
      if (field == 0) {
        showPassword = !showPassword;
      } else {
        showConfirmation = !showConfirmation;
      }
    }),
  );

  Future<void> submit() async {
    if (phone.text.trim().isEmpty || password.text.isEmpty) {
      setState(
        () => error = 'Renseignez votre téléphone et votre mot de passe.',
      );
      return;
    }

    if (!login && password.text != confirmation.text) {
      setState(() => error = 'Les mots de passe ne correspondent pas.');
      return;
    }
    final telephone = phoneNumberForApi(phone.text, countryCode);
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (login) {
        final result = await api.post('/api/users/login', {
          'telephone': telephone,
          'motDePasse': password.text,
        });
        await _finishAuthentication(result['id'].toString(), false);
      } else {
        await api.post('/api/users/registration/request-code', {
          'telephone': telephone,
        });
        if (!mounted) return;
        final userId = await Navigator.of(context).push<String>(
          MaterialPageRoute<String>(
            builder: (_) => WhatsappOtpPage.registration(
              telephone: telephone,
              password: password.text,
            ),
          ),
        );
        if (userId != null) {
          await _finishAuthentication(userId, true);
        }
      }
    } catch (exception) {
      if (mounted) {
        setState(
          () => error = api.connectionIssue.value == ConnectionIssue.none
              ? exception.toString().replaceFirst('Exception: ', '')
              : connectionIssueMessage(api.connectionIssue.value),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _finishAuthentication(String userId, bool isRegistration) async {
    try {
      await PushNotifications.instance.registerAfterLogin(
        userId,
        password.text,
      );
    } catch (pushError, stackTrace) {
      developer.log(
        'Push notifications could not be registered for this device',
        error: pushError,
        stackTrace: stackTrace,
      );
    }
    await widget.onAuthenticated(userId, isRegistration);
  }
}
