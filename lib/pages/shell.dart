import 'dart:async';

import 'package:flutter/material.dart';
import '../services/analytics.dart';
import '../components/publish_sheet.dart';
import '../components/creation_sheets.dart';
import 'feed_page.dart';
import 'applications_page.dart';
import 'help_security_page.dart';
import 'needs_page.dart';
import 'profile_page.dart';
import 'responses_page.dart';
import 'search_page.dart';
import 'store_page.dart';
import 'contact_page.dart';
import 'admin_page.dart';
import 'subscription_page.dart';
import 'product_conversations_page.dart';
import 'company_dashboard_page.dart';
import 'events_page.dart';
import 'notifications_page.dart';
import 'ambassador_proposals_page.dart';
import 'ambassador_space_page.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class Shell extends StatefulWidget {
  const Shell({
    required this.userId,
    required this.onLogout,
    required this.darkMode,
    required this.onToggleTheme,
    super.key,
  });
  final String userId;
  final VoidCallback onLogout;
  final bool darkMode;
  final VoidCallback onToggleTheme;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  late Future<dynamic> drawerProfile;
  bool isAdmin = false;
  int _unreadNotifications = 0;
  Timer? _notificationRefreshTimer;

  @override
  void initState() {
    super.initState();
    drawerProfile = _loadProfile();
    _loadAdminRole();
    unawaited(_refreshUnreadNotifications());
    _notificationRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_refreshUnreadNotifications()),
    );
  }

  @override
  void dispose() {
    _notificationRefreshTimer?.cancel();
    super.dispose();
  }

  Future<dynamic> _loadProfile() => api.getProfile(widget.userId);

  Future<void> _loadAdminRole() async {
    try {
      final user = await api.get('/api/users/${widget.userId}');
      if (mounted) {
        setState(() => isAdmin = user is Map && user['role'] == 'ADMIN');
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedPage(userId: widget.userId),
      NeedsPage(userId: widget.userId),
      StorePage(userId: widget.userId),
      ProfilePage(
        userId: widget.userId,
        onRegistered: (_) {},
        onLogout: widget.onLogout,
        darkMode: widget.darkMode,
        onToggleTheme: widget.onToggleTheme,
      ),
    ];
    return Scaffold(
      extendBody: true,
      onDrawerChanged: (open) {
        if (open) {
          setState(() {
            drawerProfile = _loadProfile();
          });
          unawaited(_refreshUnreadNotifications());
        }
      },
      body: Stack(
        children: [
          pages[tab],
          Positioned(
            top: 0,
            left: 8,
            child: SafeArea(
              child: Builder(
                builder: (context) => Material(
                  color: Colors.transparent,
                  child: IconButton(
                    tooltip: 'Menu',
                    onPressed: () => Scaffold.of(context).openDrawer(),
                    icon: const Icon(Icons.menu),
                  ),
                ),
              ),
            ),
          ),
          if (tab == 0)
            Positioned(
              top: 0,
              right: 8,
              child: SafeArea(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: _showNotifications,
                      icon: Badge(
                        isLabelVisible: _unreadNotifications > 0,
                        label: Text(
                          _unreadNotifications > 99
                              ? '99+'
                              : '$_unreadNotifications',
                        ),
                        child: const Icon(Icons.notifications_none),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Rechercher un utilisateur',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              SearchPage(currentUserId: widget.userId),
                        ),
                      ),
                      icon: const Icon(Icons.search),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      drawer: _buildDrawer(),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
          child: SizedBox(
            height: 70,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Container(
                  height: 58,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .14),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      _navItem(0, Icons.home_outlined, 'Accueil'),
                      _navItem(1, Icons.handyman_outlined, 'Missions'),
                      Expanded(
                        child: Center(
                          child: Tooltip(
                            message:
                                'Créer une réalisation, une mission ou un produit',
                            child: GestureDetector(
                              onTap: openPublisher,
                              child: Container(
                                width: 62,
                                height: 62,
                                decoration: const BoxDecoration(
                                  color: orange,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add,
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      _navItem(2, Icons.storefront_outlined, 'Produits'),
                      _navItem(3, Icons.person_outline, 'Profil'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        if (tab == index) return;
        analytics.track(
          widget.userId,
          'feature_used',
          feature: const ['feed', 'jobs', 'store', 'profile'][index],
        );
        setState(() => tab = index);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: tab == index ? green : Colors.grey.shade600),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: tab == index ? green : Colors.grey.shade600,
                fontWeight: tab == index ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildDrawer() => Drawer(
    child: SafeArea(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          FutureBuilder<dynamic>(
            future: drawerProfile,
            builder: (_, snapshot) {
              final data = snapshot.data is Map<String, dynamic>
                  ? snapshot.data as Map<String, dynamic>
                  : null;
              final name = data?['nom']?.toString();
              final photo = data?['photoUrl']?.toString();
              return DrawerHeader(
                decoration: const BoxDecoration(color: green),
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => tab = 3);
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: Colors.white,
                        backgroundImage:
                            photo != null && photo.isNotEmpty && photo != 'null'
                            ? NetworkImage(api.resolveMediaUrl(photo))
                            : null,
                        child: photo == null || photo.isEmpty || photo == 'null'
                            ? const Icon(Icons.person, color: green, size: 46)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      snapshot.connectionState == ConnectionState.waiting
                          ? const Text(
                              'Chargement...',
                              style: TextStyle(color: Colors.white),
                            )
                          : Text(
                              name?.isNotEmpty == true ? name! : 'Mon profil',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ],
                  ),
                ),
              );
            },
          ),
          FutureBuilder<dynamic>(
            future: drawerProfile,
            builder: (_, snapshot) {
              final profile = snapshot.data;
              if (profile is! Map || profile['type'] != 'PARTICULIER') {
                return const SizedBox.shrink();
              }
              return _drawerItem(
                Icons.campaign_outlined,
                'Propositions ambassadeur',
                () => _push(AmbassadorProposalsPage(userId: widget.userId)),
              );
            },
          ),
          FutureBuilder<dynamic>(
            future: drawerProfile,
            builder: (_, snapshot) {
              final profile = snapshot.data;
              if (profile is! Map || profile['type'] != 'PARTICULIER') {
                return const SizedBox.shrink();
              }
              return _drawerItem(
                Icons.business_outlined,
                'Mes entreprises ambassadrices',
                () => _push(AmbassadorSpacePage(userId: widget.userId)),
              );
            },
          ),
          _drawerItem(
            Icons.search,
            'Rechercher un profil ou une entreprise',
            () => _push(SearchPage(currentUserId: widget.userId)),
          ),
          _drawerItem(
            Icons.assignment_outlined,
            'Mes candidatures',
            () => _push(ApplicationsPage(userId: widget.userId)),
          ),
          _drawerItem(
            Icons.notifications_none,
            'Réponses reçues',
            () => _push(ResponsesPage(userId: widget.userId)),
          ),
          _drawerItem(
            Icons.notifications_active_outlined,
            'Notifications',
            () => _push(const NotificationsPage()),
            badgeCount: _unreadNotifications,
          ),
          _drawerItem(
            Icons.chat_outlined,
            'Messages produits',
            () => _push(ProductConversationsPage(userId: widget.userId)),
          ),
          _drawerItem(
            Icons.card_membership_outlined,
            'Mon abonnement',
            () => _push(SubscriptionPage(userId: widget.userId)),
          ),
          _drawerItem(
            Icons.school_outlined,
            'Formations et séminaires',
            () => _push(EventsPage(userId: widget.userId)),
          ),
          FutureBuilder<dynamic>(
            future: drawerProfile,
            builder: (_, snapshot) {
              final profile = snapshot.data;
              if (profile is! Map || profile['type'] != 'ENTREPRISE') {
                return const SizedBox.shrink();
              }
              return _drawerItem(
                Icons.business_center_outlined,
                'Espace entreprise',
                () => _push(CompanyDashboardPage(userId: widget.userId)),
              );
            },
          ),
          _drawerItem(
            Icons.help_outline,
            'Aide et sécurité',
            () => _push(const HelpSecurityPage()),
          ),
          _drawerItem(
            Icons.mail_outline,
            'Nous contacter',
            () => _push(const ContactPage()),
          ),
          if (isAdmin)
            _drawerItem(
              Icons.admin_panel_settings_outlined,
              'Administration',
              () => _push(AdminPage(userId: widget.userId)),
            ),
          const Divider(),
          _drawerItem(
            widget.darkMode
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            widget.darkMode ? 'Mode clair' : 'Mode sombre',
            () {
              Navigator.pop(context);
              widget.onToggleTheme();
            },
          ),
          _drawerItem(Icons.logout, 'Déconnexion', () {
            Navigator.pop(context);
            widget.onLogout();
          }, color: red),
        ],
      ),
    ),
  );

  Widget _drawerItem(
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color? color,
    int badgeCount = 0,
  }) => ListTile(
    leading: Icon(icon, color: color),
    title: Text(label),
    trailing: badgeCount > 0
        ? Badge(label: Text(badgeCount > 99 ? '99+' : '$badgeCount'))
        : null,
    onTap: onTap,
  );

  Future<void> _push(Widget page) async {
    Navigator.pop(context);
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    await _refreshUnreadNotifications();
  }

  Future<void> _showNotifications() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NotificationsPage()));
    await _refreshUnreadNotifications();
  }

  Future<void> _refreshUnreadNotifications() async {
    try {
      final response = await api.get(
        '/api/notifications/utilisateur/${widget.userId}',
      );
      if (response is! List) {
        throw const FormatException('Liste de notifications invalide.');
      }
      final count = response
          .whereType<Map<String, dynamic>>()
          .where((notification) => notification['lue'] != true)
          .length;
      if (mounted && count != _unreadNotifications) {
        setState(() => _unreadNotifications = count);
      }
    } catch (error) {
      debugPrint(
        'Impossible de mettre à jour le badge de notifications : $error',
      );
    }
  }

  Future<void> openPublisher() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Que voulez-vous publier ?',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Une réalisation'),
              onTap: () => Navigator.pop(sheetContext, 'publication'),
            ),
            ListTile(
              leading: const Icon(Icons.work_outline),
              title: const Text('Un besoin'),
              onTap: () => Navigator.pop(sheetContext, 'need'),
            ),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Un produit'),
              onTap: () => Navigator.pop(sheetContext, 'product'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'need') {
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => PublishNeedSheet(userId: widget.userId),
      );
    } else if (choice == 'product') {
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => PublishProductSheet(userId: widget.userId),
      );
    } else if (choice == 'publication') {
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => PublishSheet(userId: widget.userId),
      );
    }
  }
}
