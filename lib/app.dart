import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pages/auth_page.dart';
import 'pages/profile_setup_page.dart';
import 'pages/shell.dart';
import 'theme/app_theme.dart';

final RouteObserver<ModalRoute<void>> kwataRouteObserver =
    RouteObserver<ModalRoute<void>>();

class KwataJobApp extends StatelessWidget {
  const KwataJobApp({super.key});

  @override
  Widget build(BuildContext context) => const _ThemedApp();
}

class _ThemedApp extends StatefulWidget {
  const _ThemedApp();

  @override
  State<_ThemedApp> createState() => _ThemedAppState();
}

class _ThemedAppState extends State<_ThemedApp> {
  bool darkMode = false;

  @override
  void initState() {
    super.initState();
    loadTheme();
  }

  Future<void> loadTheme() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => darkMode = preferences.getBool('dark_mode') ?? false);
    }
  }

  Future<void> toggleTheme() async {
    final next = !darkMode;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('dark_mode', next);
    if (mounted) setState(() => darkMode = next);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'KwataJob',
    theme: buildAppTheme(),
    darkTheme: buildDarkTheme(),
    themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
    navigatorObservers: [kwataRouteObserver],
    home: AuthGate(darkMode: darkMode, onToggleTheme: toggleTheme),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({
    required this.darkMode,
    required this.onToggleTheme,
    super.key,
  });
  final bool darkMode;
  final VoidCallback onToggleTheme;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? userId;
  bool profileComplete = false;

  @override
  void initState() {
    super.initState();
    restoreSession();
  }

  Future<void> restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    final savedUserId = preferences.getString('user_id');
    if (savedUserId == null) {
      return;
    }
    final registrationPending =
        preferences.getBool('registration_pending_$savedUserId') ?? false;
    if (registrationPending) {
      if (mounted) {
        setState(() {
          userId = savedUserId;
          profileComplete = false;
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        userId = savedUserId;
        profileComplete = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (userId == null) return AuthPage(onAuthenticated: authenticate);
    if (profileComplete != true)
      return ProfileSetupPage(
        userId: userId!,
        onDone: () async {
          final preferences = await SharedPreferences.getInstance();
          await preferences.remove('registration_pending_${userId!}');
          if (mounted) setState(() => profileComplete = true);
        },
      );
    return Shell(
      userId: userId!,
      onLogout: logout,
      darkMode: widget.darkMode,
      onToggleTheme: widget.onToggleTheme,
    );
  }

  Future<void> authenticate(String id, bool isRegistration) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('user_id', id);
    await preferences.setBool('registration_pending_$id', isRegistration);

    final hasProfile = !isRegistration;
    if (mounted) {
      setState(() {
        userId = id;
        profileComplete = hasProfile;
      });
    }
  }

  Future<void> logout() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('user_id');
    if (mounted) {
      setState(() {
        userId = null;
        profileComplete = false;
      });
    }
  }
}
