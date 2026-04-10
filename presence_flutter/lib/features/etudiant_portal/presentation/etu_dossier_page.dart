import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../features/auth/presentation/auth_controller.dart';
import '../../../shared/models/models.dart';

/// Vue complète : graphiques, modules, séances (export PDF réservé au professeur).
class EtuDossierPage extends ConsumerStatefulWidget {
  const EtuDossierPage({super.key});

  @override
  ConsumerState<EtuDossierPage> createState() => _EtuDossierPageState();
}

class _EtuDossierPageState extends ConsumerState<EtuDossierPage> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<PresenceDto>? _presences;
  List<ModuleStatsEtudiantDto>? _parModule;
  EtudiantPresenceStatsDto? _stats;
  EtudiantStatsMiniDto? _mini;
  Object? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    final ds = ref.read(appDataSourceProvider);
    final user = ref.read(authControllerProvider).user;
    final idEt = user?.idEtudiant;
    if (idEt == null) {
      setState(() {
        _err = 'Profil étudiant incomplet';
        _loading = false;
      });
      return;
    }
    try {
      final pres = await ds.mesPresencesEtudiant();
      final mod = await ds.etudiantStatsParModule();
      final st = await ds.statsEtudiant(idEt);
      final mini = await ds.etudiantStatsMini();
      if (!mounted) return;
      setState(() {
        _presences = pres;
        _parModule = mod;
        _stats = st;
        _mini = mini;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_err != null) {
      return Center(child: Text('$_err', style: TextStyle(color: cs.error)));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            'Mon dossier de présences',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Synthèse'),
            Tab(text: 'Par module'),
            Tab(text: 'Séances'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _SynthTab(
                mini: _mini,
                stats: _stats,
                parModule: _parModule,
                onRefresh: _load,
              ),
              _ModulesTab(parModule: _parModule!),
              _SeancesTab(presences: _presences!),
            ],
          ),
        ),
      ],
    );
  }
}

class _SynthTab extends StatelessWidget {
  const _SynthTab({this.mini, this.stats, this.parModule, required this.onRefresh});

  final EtudiantStatsMiniDto? mini;
  final EtudiantPresenceStatsDto? stats;
  final List<ModuleStatsEtudiantDto>? parModule;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (mini == null) {
      return const SizedBox.shrink();
    }
    final total = mini!.presents + mini!.absents + mini!.retards + mini!.justifies;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          if (stats != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Indicateurs globaux', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Text(
                      'Taux de présence (lignes enregistrées) : ${stats!.tauxPresencePct.toStringAsFixed(1)} %',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.primary),
                    ),
                    Text('Séances prévues pour la filière : ${stats!.totalSeancesFiliere}'),
                    Text('Lignes de présence : ${stats!.totalPresences}'),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: total == 0
                    ? const Center(child: Text('Pas encore de données'))
                    : PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 48,
                          sections: [
                            PieChartSectionData(
                              value: mini!.presents.toDouble(),
                              title: 'P\n${mini!.presents}',
                              color: Colors.green.shade600,
                              radius: 52,
                            ),
                            PieChartSectionData(
                              value: mini!.absents.toDouble(),
                              title: 'A\n${mini!.absents}',
                              color: Colors.deepOrange.shade400,
                              radius: 52,
                            ),
                            PieChartSectionData(
                              value: mini!.retards.toDouble(),
                              title: 'R\n${mini!.retards}',
                              color: Colors.amber.shade700,
                              radius: 52,
                            ),
                            PieChartSectionData(
                              value: mini!.justifies.toDouble(),
                              title: 'J\n${mini!.justifies}',
                              color: cs.tertiary,
                              radius: 52,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Légende : P Présent · A Absent · R Retard · J Justifié', style: Theme.of(context).textTheme.bodySmall),
          if (parModule != null && parModule!.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Taux par module (%)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16, top: 16, left: 8, bottom: 8),
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 100,
                      barTouchData: BarTouchData(enabled: true),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, m) {
                              final i = v.toInt();
                              if (i < 0 || i >= parModule!.length) {
                                return const SizedBox.shrink();
                              }
                              final name = parModule![i].nomModule;
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  name.length > 8 ? '${name.substring(0, 8)}…' : name,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: FlGridData(show: true, drawVerticalLine: false),
                      borderData: FlBorderData(show: false),
                      barGroups: [
                        for (var i = 0; i < parModule!.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: parModule![i].tauxPresencePct.clamp(0, 100),
                                width: 16,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                color: cs.primary,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModulesTab extends StatelessWidget {
  const _ModulesTab({required this.parModule});

  final List<ModuleStatsEtudiantDto> parModule;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: parModule.length,
      itemBuilder: (context, i) {
        final m = parModule[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.nomModule, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Chip('Séances filière', '${m.nbSeancesModuleFiliere}'),
                    _Chip('Présent', '${m.nbPresent}', Colors.green),
                    _Chip('Absent', '${m.nbAbsent}', Colors.orange),
                    _Chip('Retard', '${m.nbRetard}', Colors.amber.shade800),
                    _Chip('Justifié', '${m.nbJustifie}', Colors.indigo),
                    _Chip('Taux', '${m.tauxPresencePct.toStringAsFixed(1)} %', Theme.of(context).colorScheme.primary),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.value, [this.c]);
  final String label;
  final String value;
  final Color? c;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label : $value', style: TextStyle(fontSize: 12, color: c)),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _SeancesTab extends StatelessWidget {
  const _SeancesTab({required this.presences});

  final List<PresenceDto> presences;

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMEd('fr_FR');
    final sorted = [...presences]..sort((a, b) {
        final da = a.dateSeance != null ? DateTime.parse(a.dateSeance!) : DateTime(1970);
        final db = b.dateSeance != null ? DateTime.parse(b.dateSeance!) : DateTime(1970);
        return db.compareTo(da);
      });
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      itemBuilder: (context, i) {
        final p = sorted[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(p.nomModule ?? 'Module'),
            subtitle: Text(
              '${p.dateSeance != null ? df.format(DateTime.parse(p.dateSeance!)) : '—'} · ${p.statut}',
            ),
            trailing: Icon(_iconFor(p.statut), color: _colorFor(p.statut)),
          ),
        );
      },
    );
  }

  IconData _iconFor(String s) {
    switch (s) {
      case 'Present':
        return Icons.check_circle_rounded;
      case 'Absent':
        return Icons.cancel_rounded;
      case 'Retard':
        return Icons.schedule_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _colorFor(String s) {
    switch (s) {
      case 'Present':
        return Colors.green;
      case 'Absent':
        return Colors.deepOrange;
      case 'Retard':
        return Colors.amber.shade800;
      default:
        return Colors.indigo;
    }
  }
}
