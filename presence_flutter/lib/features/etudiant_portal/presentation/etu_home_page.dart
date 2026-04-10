import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../auth/presentation/auth_controller.dart';

class EtuHomePage extends ConsumerStatefulWidget {
  const EtuHomePage({super.key});

  @override
  ConsumerState<EtuHomePage> createState() => _EtuHomePageState();
}

class _EtuHomePageState extends ConsumerState<EtuHomePage> {
  EtudiantStatsMiniDto? _stats;
  EtudiantAccueilDto? _accueil;
  Object? _err;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authControllerProvider.notifier).loadUser();
    });
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final ds = ref.read(appDataSourceProvider);
      final results = await Future.wait([ds.etudiantStatsMini(), ds.etudiantAccueilInfos()]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as EtudiantStatsMiniDto;
        _accueil = results[1] as EtudiantAccueilDto;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = ref.watch(authControllerProvider).user;
    final acc = _accueil;
    final st = _stats;

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_err != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('$_err', style: TextStyle(color: cs.error)),
                      ),
                    )
                  else if (acc == null || st == null)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [
                            cs.primary.withValues(alpha: 0.95),
                            cs.primaryContainer.withValues(alpha: 0.9),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: 0.25),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bonjour, ${acc.prenom}',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: cs.onPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.nomComplet ?? '${acc.prenom} ${acc.nom}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: cs.onPrimary.withValues(alpha: 0.92),
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          if (acc.nomFiliere != null) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(Icons.school_rounded, size: 18, color: cs.onPrimary.withValues(alpha: 0.9)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    acc.nomFiliere!,
                                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          color: cs.onPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _HeaderStat(
                                  label: 'Taux de présence',
                                  value: '${acc.tauxPresencePct.toStringAsFixed(1)} %',
                                  icon: Icons.pie_chart_outline_rounded,
                                  color: cs.onPrimary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _HeaderStat(
                                  label: 'Lignes enregistrées',
                                  value: '${acc.nbPresencesEnregistrees}',
                                  icon: Icons.fact_check_outlined,
                                  color: cs.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Vue d’ensemble',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _MiniChip(icon: Icons.event_rounded, label: 'Séances', value: '${st.totalSeances}', color: cs.primary),
                        _MiniChip(icon: Icons.check_circle_rounded, label: 'Présent', value: '${st.presents}', color: Colors.green.shade700),
                        _MiniChip(icon: Icons.cancel_outlined, label: 'Absent', value: '${st.absents}', color: Colors.orange.shade800),
                        _MiniChip(icon: Icons.schedule_rounded, label: 'Retard', value: '${st.retards}', color: Colors.amber.shade800),
                        _MiniChip(icon: Icons.description_outlined, label: 'Justifié', value: '${st.justifies}', color: cs.tertiary),
                      ],
                    ),
                    if (acc.modules.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Mes modules (aperçu)',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      ...acc.modules.map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              leading: Icon(Icons.menu_book_rounded, color: cs.primary),
                              title: Text(m.nomModule, style: const TextStyle(fontWeight: FontWeight.w700)),
                              trailing: Text(
                                '${m.tauxPresencePct.toStringAsFixed(0)} %',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: cs.primary,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (acc.professeurs.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Intervenants sur votre filière',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: acc.professeurs
                            .map(
                              (p) => Chip(
                                avatar: Icon(Icons.person_outline_rounded, size: 18, color: cs.primary),
                                label: Text('${p.prenom} ${p.nom}'),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => context.go('/etudiant/dossier'),
                      icon: const Icon(Icons.folder_special_rounded),
                      label: const Text('Dossier complet (graphiques)'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/etudiant/historique'),
                      icon: const Icon(Icons.history_rounded),
                      label: const Text('Historique ligne à ligne'),
                    ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.value, required this.icon, required this.color});

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color.withValues(alpha: 0.85)),
                  maxLines: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: color),
          ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.icon, required this.label, required this.value, required this.color});

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
