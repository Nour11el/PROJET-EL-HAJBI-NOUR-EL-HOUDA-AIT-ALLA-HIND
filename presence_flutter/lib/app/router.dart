import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/routing/landing_route.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/etudiant_portal/presentation/etu_dossier_page.dart';
import '../features/etudiant_portal/presentation/etu_historique_page.dart';
import '../features/etudiant_portal/presentation/etu_home_page.dart';
import '../features/etudiants/presentation/etudiants_page.dart';
import '../features/filieres/presentation/filieres_page.dart';
import '../features/historique/presentation/historique_page.dart';
import '../features/modules/presentation/modules_page.dart';
import '../features/presences/presentation/presence_session_page.dart';
import '../features/prof/presentation/prof_etudiants_qr_page.dart';
import '../features/prof/presentation/prof_home_page.dart';
import '../features/prof/presentation/prof_modules_page.dart';
import '../features/prof/presentation/prof_seance_detail_page.dart';
import '../features/prof/presentation/prof_seances_page.dart';
import '../features/prof/presentation/prof_stats_page.dart';
import '../features/professeurs/presentation/professeurs_page.dart';
import '../features/seances/presentation/seances_page.dart';
import '../features/public/presentation/public_etudiant_qr_page.dart';
import '../features/statistics/presentation/statistics_page.dart';
import '../shared/widgets/etudiant_shell.dart';
import '../shared/widgets/main_shell.dart';
import '../shared/widgets/prof_shell.dart';

final _routerRefreshProvider = Provider<ValueNotifier<int>>((ref) {
  final tick = ValueNotifier(0);
  ref.listen(authControllerProvider, (previous, next) => tick.value++);
  return tick;
});

final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(_routerRefreshProvider);
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loggedIn = auth.isAuthenticated;
      final loc = state.matchedLocation;
      final loggingIn = loc == '/login';
      final publicQr = loc.startsWith('/public/');

      if (publicQr) {
        return null;
      }

      if (!loggedIn && !loggingIn) {
        return '/login';
      }
      if (loggedIn) {
        return authRedirectGuard(
          loggedIn: true,
          matchedLocation: loc,
          role: auth.user?.role,
        );
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/public/etudiant-qr',
        builder: (context, state) => PublicEtudiantQrPage(
          initialToken: state.uri.queryParameters['token'],
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/prof',
        redirect: (context, state) {
          final p = state.uri.path;
          if (p == '/prof' || p == '/prof/') {
            return '/prof/accueil';
          }
          return null;
        },
        routes: [
          ShellRoute(
            builder: (context, state, child) => ProfShell(child: child),
            routes: [
              GoRoute(
                path: 'accueil',
                builder: (context, state) => const ProfHomePage(),
              ),
              GoRoute(
                path: 'stats',
                builder: (context, state) => const ProfStatsPage(),
              ),
              GoRoute(
                path: 'etudiants-qr',
                builder: (context, state) => const ProfEtudiantsQrPage(),
              ),
              GoRoute(
                path: 'seances',
                builder: (context, state) => const ProfSeancesPage(),
              ),
              GoRoute(
                path: 'modules',
                builder: (context, state) => const ProfModulesPage(),
              ),
              GoRoute(
                path: 'seance/:id',
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return ProfSeanceDetailPage(idSeance: id);
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/etudiant',
        redirect: (context, state) {
          final p = state.uri.path;
          if (p == '/etudiant' || p == '/etudiant/') {
            return '/etudiant/accueil';
          }
          return null;
        },
        routes: [
          ShellRoute(
            builder: (context, state, child) => EtudiantShell(child: child),
            routes: [
              GoRoute(
                path: 'accueil',
                builder: (context, state) => const EtuHomePage(),
              ),
              GoRoute(
                path: 'dossier',
                builder: (context, state) => const EtuDossierPage(),
              ),
              GoRoute(
                path: 'historique',
                builder: (context, state) => const EtuHistoriquePage(),
              ),
            ],
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/filieres',
            builder: (context, state) => const FilieresPage(),
          ),
          GoRoute(
            path: '/modules',
            builder: (context, state) => const ModulesPage(),
          ),
          GoRoute(
            path: '/professeurs',
            builder: (context, state) => const ProfesseursPage(),
          ),
          GoRoute(
            path: '/etudiants',
            builder: (context, state) => const EtudiantsPage(),
          ),
          GoRoute(
            path: '/seances',
            builder: (context, state) => const SeancesPage(),
          ),
          GoRoute(
            path: '/seances/:id/presences',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return PresenceSessionPage(idSeance: id);
            },
          ),
          GoRoute(
            path: '/historique',
            builder: (context, state) => const HistoriquePage(),
          ),
          GoRoute(
            path: '/statistiques',
            builder: (context, state) => const StatisticsPage(),
          ),
        ],
      ),
    ],
  );
});
