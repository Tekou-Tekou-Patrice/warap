import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_navigator.dart';
import 'services/analytics.dart';
import 'pages/auth_page.dart';
import 'pages/profile_setup_page.dart';
import 'pages/shell.dart';
import 'theme/app_theme.dart';
import 'services/api.dart';
import 'services/connection_status.dart';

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
    navigatorKey: navigatorKey,
    debugShowCheckedModeBanner: false,
    title: 'WARAP',
    theme: buildAppTheme(),
    darkTheme: buildDarkTheme(),
    themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
    navigatorObservers: [kwataRouteObserver],
    builder: (context, child) => ValueListenableBuilder<ConnectionIssue>(
      valueListenable: api.connectionIssue,
      builder: (context, issue, _) {
        final app = child ?? const SizedBox.shrink();
        return Column(
          children: [
            ConnectionStatusBanner(issue: api.connectionIssue),
            Expanded(
              child: issue == ConnectionIssue.none
                  ? app
                  : MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: app,
                    ),
            ),
          ],
        );
      },
    ),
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

class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  String? userId;
  bool profileComplete = false;
  String? _analyticsUserId;
  String? _analyticsSessionId;
  Timer? _analyticsHeartbeat;
  bool _analyticsConnected = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    restoreSession();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _analyticsHeartbeat?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _connectAnalytics();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _disconnectAnalytics();
    }
  }

  void _startAnalyticsSession(String id, {required bool registered}) {
    _disconnectAnalytics();
    _analyticsUserId = id;
    _analyticsSessionId = analytics.newSessionId();
    if (registered) {
      analytics.track(
        id,
        'user_registered',
        sessionId: _analyticsSessionId,
      );
    }
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.hidden) {
      _connectAnalytics();
    }
  }

  void _connectAnalytics() {
    final id = _analyticsUserId;
    if (id == null || _analyticsConnected) return;
    _analyticsConnected = true;
    analytics.track(id, 'user_connected', sessionId: _analyticsSessionId);
    _analyticsHeartbeat?.cancel();
    _analyticsHeartbeat = Timer.periodic(
      const Duration(seconds: 30),
      (_) => analytics.track(id, 'session_heartbeat', sessionId: _analyticsSessionId),
    );
  }

  void _disconnectAnalytics() {
    final id = _analyticsUserId;
    if (id == null || !_analyticsConnected) return;
    _analyticsConnected = false;
    _analyticsHeartbeat?.cancel();
    _analyticsHeartbeat = null;
    analytics.track(id, 'user_disconnected', sessionId: _analyticsSessionId);
  }

  Future<void> restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    final savedUserId = preferences.getString('user_id');
    if (savedUserId == null) {
      return;
    }
    _startAnalyticsSession(savedUserId, registered: false);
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
    if (profileComplete != true) {
      return ProfileSetupPage(
        userId: userId!,
        onDone: () async {
          final preferences = await SharedPreferences.getInstance();
          await preferences.remove('registration_pending_${userId!}');
          if (mounted) setState(() => profileComplete = true);
        },
      );
    }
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
    _startAnalyticsSession(id, registered: isRegistration);

    final hasProfile = !isRegistration;
    if (mounted) {
      setState(() {
        userId = id;
        profileComplete = hasProfile;
      });
    }
  }

  Future<void> logout() async {
    _disconnectAnalytics();
    _analyticsUserId = null;
    _analyticsSessionId = null;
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
