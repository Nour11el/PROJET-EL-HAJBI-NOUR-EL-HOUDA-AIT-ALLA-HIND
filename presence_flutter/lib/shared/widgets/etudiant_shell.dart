import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/role_themes.dart';
import '../../features/auth/presentation/auth_controller.dart';
import 'estc_branding_logo.dart';

class EtudiantShell extends ConsumerWidget {
  const EtudiantShell({super.key, required this.child});

  final Widget child;

  static int _index(String loc) {
    if (loc.startsWith('/etudiant/historique')) return 2;
    if (loc.startsWith('/etudiant/dossier')) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = GoRouterState.of(context).uri.toString();
    final idx = _index(loc);

    return Theme(
      data: etudiantPortalTheme(Theme.of(context).brightness),
      child: Scaffold(
        body: Column(
          children: [
            Material(
              elevation: 0,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.88),
                    ],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      const EstcBrandingLogo(height: 40, maxWidth: 132, onDarkBackground: true),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Espace étudiant',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Présences & statistiques',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Déconnexion',
                        onPressed: () async {
                          await ref.read(authControllerProvider.notifier).logout();
                          if (context.mounted) context.go('/login');
                        },
                        icon: const Icon(Icons.logout_rounded, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: child),
            NavigationBar(
              selectedIndex: idx.clamp(0, 2),
              onDestinationSelected: (i) {
                if (i == 0) context.go('/etudiant/accueil');
                if (i == 1) context.go('/etudiant/dossier');
                if (i == 2) context.go('/etudiant/historique');
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: 'Accueil',
                ),
                NavigationDestination(
                  icon: Icon(Icons.folder_special_outlined),
                  selectedIcon: Icon(Icons.folder_special),
                  label: 'Dossier',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history),
                  label: 'Historique',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
