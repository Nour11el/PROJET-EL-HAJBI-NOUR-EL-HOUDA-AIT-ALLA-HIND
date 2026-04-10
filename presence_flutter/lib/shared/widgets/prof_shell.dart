import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/role_themes.dart';
import '../../features/auth/presentation/auth_controller.dart';
import 'estc_branding_logo.dart';

class ProfShell extends ConsumerWidget {
  const ProfShell({super.key, required this.child});

  final Widget child;

  static int _index(String loc) {
    if (loc.startsWith('/prof/seance/')) return -1;
    if (loc.startsWith('/prof/stats')) return 1;
    if (loc.startsWith('/prof/etudiants-qr')) return 2;
    if (loc.startsWith('/prof/seances')) return 3;
    if (loc.startsWith('/prof/modules')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = GoRouterState.of(context).uri.toString();
    final idx = _index(loc);
    final hideNav = idx < 0;

    return Theme(
      data: profPortalTheme(Theme.of(context).brightness),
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
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.85),
                    ],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                child: Row(
                  children: [
                      const EstcBrandingLogo(height: 40, maxWidth: 132, onDarkBackground: true),
                      const SizedBox(width: 10),
                      if (hideNav)
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                          onPressed: () => context.pop(),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hideNav ? 'Séance' : 'Espace professeur',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              hideNav ? 'Émargement' : 'Gestion des cours',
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
            if (!hideNav)
              NavigationBar(
                selectedIndex: idx.clamp(0, 4),
                onDestinationSelected: (i) {
                  if (i == 0) context.go('/prof/accueil');
                  if (i == 1) context.go('/prof/stats');
                  if (i == 2) context.go('/prof/etudiants-qr');
                  if (i == 3) context.go('/prof/seances');
                  if (i == 4) context.go('/prof/modules');
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Accueil',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.insights_outlined),
                    selectedIcon: Icon(Icons.insights_rounded),
                    label: 'Stats',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.badge_outlined),
                    selectedIcon: Icon(Icons.badge_rounded),
                    label: 'QR élèves',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.event_note_outlined),
                    selectedIcon: Icon(Icons.event_note),
                    label: 'Séances',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined),
                    selectedIcon: Icon(Icons.menu_book),
                    label: 'Modules',
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
