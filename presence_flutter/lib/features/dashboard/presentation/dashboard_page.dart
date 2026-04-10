import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart' show useSqliteMode;
import '../../../core/theme/app_theme.dart';
import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../auth/presentation/auth_controller.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  AsyncSnapshot<DashboardStatsDto>? _snap;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      ref.read(authControllerProvider.notifier).loadUser();
    });
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _snap = const AsyncSnapshot.waiting());
    try {
      final remote = ref.read(remoteDataSourceProvider);
      final d = await remote.dashboardStats().timeout(
            const Duration(seconds: 25),
            onTimeout: () => throw Exception(
              useSqliteMode
                  ? 'Délai dépassé : la base SQLite locale ne répond pas.'
                  : 'Délai dépassé : l’API ne répond pas. Vérifiez que uvicorn tourne sur le même port que dans api_constants.dart (ex. 8001) et que le proxy Windows ne bloque pas localhost.',
            ),
          );
      if (!mounted) return;
      setState(() => _snap = AsyncSnapshot.withData(ConnectionState.done, d));
    } catch (e, st) {
      if (!mounted) return;
      setState(() => _snap = AsyncSnapshot.withError(ConnectionState.done, e, st));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final snap = _snap;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tableau de bord',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (user != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${user.nomComplet ?? user.email} · ${user.role}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (snap == null || snap.connectionState == ConnectionState.waiting)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.45,
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Chargement des statistiques…', style: TextStyle(color: Colors.black54)),
                      ],
                    ),
                  ),
                ),
              )
            else if (snap.hasError)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.cloud_off, size: 48, color: Colors.orange.shade700),
                      const SizedBox(height: 12),
                      Text(
                        'Impossible de charger les données.\n${snap.error}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Réessayer'),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Vérifiez que l’API tourne (ex. http://127.0.0.1:8001/docs) et le même port que dans api_constants.dart.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 360,
                    mainAxisExtent: 120,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildListDelegate([
                    StatCard(
                      title: 'Professeurs',
                      value: '${snap.data!.nbProfesseurs}',
                      icon: Icons.person_search,
                    ),
                    StatCard(
                      title: 'Modules',
                      value: '${snap.data!.nbModules}',
                      icon: Icons.menu_book,
                    ),
                    StatCard(
                      title: 'Filières',
                      value: '${snap.data!.nbFilieres}',
                      icon: Icons.school,
                    ),
                    StatCard(
                      title: 'Étudiants',
                      value: '${snap.data!.nbEtudiants}',
                      icon: Icons.groups,
                    ),
                    StatCard(
                      title: 'Séances',
                      value: '${snap.data!.nbSeances}',
                      icon: Icons.event,
                    ),
                    StatCard(
                      title: 'Présences',
                      value: '${snap.data!.nbPresences}',
                      icon: Icons.fact_check,
                    ),
                  ]),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _QuickTile(
                        icon: Icons.school,
                        label: 'Filières',
                        onTap: () => context.go('/filieres'),
                      ),
                      _QuickTile(
                        icon: Icons.menu_book,
                        label: 'Modules',
                        onTap: () => context.go('/modules'),
                      ),
                      _QuickTile(
                        icon: Icons.person,
                        label: 'Professeurs',
                        onTap: () => context.go('/professeurs'),
                      ),
                      _QuickTile(
                        icon: Icons.groups,
                        label: 'Étudiants',
                        onTap: () => context.go('/etudiants'),
                      ),
                      _QuickTile(
                        icon: Icons.event,
                        label: 'Séances',
                        onTap: () => context.go('/seances'),
                      ),
                      _QuickTile(
                        icon: Icons.bar_chart,
                        label: 'Statistiques',
                        onTap: () => context.go('/statistiques'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minWidth: 200, maxWidth: 280),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.outlineSoft),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black26),
            ],
          ),
        ),
      ),
    );
  }
}
