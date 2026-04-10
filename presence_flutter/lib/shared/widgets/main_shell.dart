import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'estc_branding_logo.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.child});
  final Widget child;

  static int _indexForLocation(String loc) {
    if (loc.startsWith('/dashboard')) return 0;
    if (loc.startsWith('/filieres')) return 1;
    if (loc.startsWith('/modules')) return 2;
    if (loc.startsWith('/professeurs')) return 3;
    if (loc.startsWith('/etudiants')) return 4;
    if (loc.contains('/seances/') && loc.contains('/presences')) return 5;
    if (loc.startsWith('/seances')) return 5;
    if (loc.startsWith('/historique')) return 6;
    if (loc.startsWith('/statistiques')) return 7;
    return 0;
  }

  void _go(BuildContext context, int i) {
    switch (i) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        context.go('/filieres');
        break;
      case 2:
        context.go('/modules');
        break;
      case 3:
        context.go('/professeurs');
        break;
      case 4:
        context.go('/etudiants');
        break;
      case 5:
        context.go('/seances');
        break;
      case 6:
        context.go('/historique');
        break;
      case 7:
        context.go('/statistiques');
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = GoRouterState.of(context).uri.toString();
    final selected = _indexForLocation(loc);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        if (wide) {
          return Scaffold(
            body: Column(
              children: [
                Material(
                  elevation: 0,
                  child: Container(
                    height: 56,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1E3A5F), Color(0xFF2563EB)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        const EstcBrandingLogo(height: 38, maxWidth: 168, onDarkBackground: true),
                        const SizedBox(width: 14),
                        Text(
                          'Présence Étudiants',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Déconnexion',
                          onPressed: () async {
                            await ref.read(authControllerProvider.notifier).logout();
                            if (context.mounted) context.go('/login');
                          },
                          icon: const Icon(Icons.logout, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFF8FAFC), Color(0xFFEFF6FF)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: NavigationRail(
                  selectedIndex: selected,
                  onDestinationSelected: (i) => _go(context, i),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Colors.transparent,
                  indicatorColor: const Color(0xFF2563EB).withValues(alpha: 0.18),
                  selectedIconTheme: const IconThemeData(color: Color(0xFF1D4ED8)),
                  selectedLabelTextStyle: const TextStyle(color: Color(0xFF1D4ED8), fontWeight: FontWeight.w600, fontSize: 12),
                  unselectedIconTheme: IconThemeData(color: Colors.grey.shade700),
                  destinations: const [
                    NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Tableau')),
                    NavigationRailDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school), label: Text('Filières')),
                    NavigationRailDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: Text('Modules')),
                    NavigationRailDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: Text('Professeurs')),
                    NavigationRailDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: Text('Étudiants')),
                    NavigationRailDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event), label: Text('Séances')),
                    NavigationRailDestination(icon: Icon(Icons.history), selectedIcon: Icon(Icons.history), label: Text('Historique')),
                    NavigationRailDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: Text('Stats')),
                  ],
                ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const EstcBrandingLogo(height: 34, maxWidth: 140),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Présence Étudiants',
                    style: Theme.of(context).appBarTheme.titleTextStyle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () async {
                  await ref.read(authControllerProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout),
                tooltip: 'Déconnexion',
              ),
            ],
          ),
          drawer: Drawer(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF1E3A5F), Color(0xFF3B82F6)]),
                  ),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const EstcBrandingLogo(height: 40, maxWidth: 200, onDarkBackground: true),
                        const SizedBox(height: 12),
                        const Text('Navigation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.dashboard),
                  title: const Text('Tableau de bord'),
                  selected: selected == 0,
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/dashboard');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.school),
                  title: const Text('Filières'),
                  selected: selected == 1,
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/filieres');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.menu_book),
                  title: const Text('Modules'),
                  selected: selected == 2,
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/modules');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text('Professeurs'),
                  selected: selected == 3,
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/professeurs');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.groups),
                  title: const Text('Étudiants'),
                  selected: selected == 4,
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/etudiants');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.event),
                  title: const Text('Séances'),
                  selected: selected == 5,
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/seances');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Historique'),
                  selected: selected == 6,
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/historique');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.bar_chart),
                  title: const Text('Statistiques'),
                  selected: selected == 7,
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/statistiques');
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Déconnexion'),
                  onTap: () async {
                    Navigator.pop(context);
                    await ref.read(authControllerProvider.notifier).logout();
                    if (context.mounted) context.go('/login');
                  },
                ),
              ],
            ),
          ),
          body: child,
        );
      },
    );
  }
}
