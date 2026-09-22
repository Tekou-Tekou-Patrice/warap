import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    drawerProfile = _loadProfile();
    _loadAdminRole();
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
                      _navItem(1, Icons.work_outline, 'Besoins'),
                      Expanded(
                        child: Center(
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
      onTap: () => setState(() => tab = index),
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
            () => _push(ResponsesPage(userId: widget.userId)),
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
            Icons.storefront_outlined,
            'Publier un produit',
            _publishProduct,
          ),
          _drawerItem(Icons.work_outline, 'Publier un besoin', _publishNeed),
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
  }) => ListTile(
    leading: Icon(icon, color: color),
    title: Text(label),
    onTap: onTap,
  );

  Future<void> _push(Widget page) async {
    Navigator.pop(context);
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _publishProduct() async {
    Navigator.pop(context);
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PublishProductSheet(userId: widget.userId),
    );
  }

  Future<void> _publishNeed() async {
    Navigator.pop(context);
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PublishNeedSheet(userId: widget.userId),
    );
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
