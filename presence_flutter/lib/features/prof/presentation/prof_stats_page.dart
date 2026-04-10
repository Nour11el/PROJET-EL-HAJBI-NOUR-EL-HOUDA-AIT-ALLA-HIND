import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pdf/attendance_pdf.dart';
import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';

/// Tableaux de bord : présences par module et par étudiant (séances du prof connecté).
class ProfStatsPage extends ConsumerStatefulWidget {
  const ProfStatsPage({super.key});

  @override
  ConsumerState<ProfStatsPage> createState() => _ProfStatsPageState();
}

class _ProfStatsPageState extends ConsumerState<ProfStatsPage> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<ModuleStatsProfDto>? _parModule;
  List<EtudiantStatsProfDto>? _parEtudiant;
  int? _filtreModuleId;
  Object? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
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
    try {
      final mods = await ds.profStatsParModule();
      final etu = await ds.profStatsEtudiants(idModule: _filtreModuleId);
      if (!mounted) return;
      setState(() {
        _parModule = mods;
        _parEtudiant = etu;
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

  Future<void> _reloadEtudiantsFor(int? moduleId) async {
    final ds = ref.read(appDataSourceProvider);
    try {
      final etu = await ds.profStatsEtudiants(idModule: moduleId);
      if (!mounted) return;
      setState(() => _parEtudiant = etu);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_err != null) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('$_err', style: TextStyle(color: cs.error))));
    }
    final mods = _parModule ?? [];
    final etus = _parEtudiant ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Statistiques de présence',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton.filledTonal(
                onPressed: () async {
                  final m = _parModule ?? [];
                  final e = _parEtudiant ?? [];
                  if (m.isEmpty && e.isEmpty) return;
                  await printProfBilanStatsPdf(parModule: m, parEtudiant: e);
                },
                icon: const Icon(Icons.picture_as_pdf_outlined),
                tooltip: 'Exporter PDF (bilan)',
              ),
              IconButton.filledTonal(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Actualiser',
              ),
            ],
          ),
        ),
        TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Par module'),
            Tab(text: 'Par étudiant'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              RefreshIndicator(
                onRefresh: _load,
                child: _ModulesCharts(modules: mods),
              ),
              RefreshIndicator(
                onRefresh: _load,
                child: _EtudiantsPanel(
                  etudiants: etus,
                  modules: mods,
                  filtreModuleId: _filtreModuleId,
                  onFiltreChanged: (v) {
                    setState(() => _filtreModuleId = v);
                    _reloadEtudiantsFor(v);
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModulesCharts extends StatelessWidget {
  const _ModulesCharts({required this.modules});

  final List<ModuleStatsProfDto> modules;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (modules.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Icon(Icons.insights_outlined, size: 56, color: cs.outline),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Aucune donnée pour l’instant.\nCréez des séances et des présences.',
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      );
    }
    var tP = 0, tA = 0, tR = 0, tJ = 0;
    for (final m in modules) {
      tP += m.nbPresent;
      tA += m.nbAbsent;
      tR += m.nbRetard;
      tJ += m.nbJustifie;
    }
    final total = tP + tA + tR + tJ;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        Text('Vue globale (vos séances)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: total == 0
              ? Center(child: Text('Pas encore de lignes de présence.', style: TextStyle(color: cs.onSurfaceVariant)))
              : PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 44,
                    sections: [
                      if (tP > 0)
                        PieChartSectionData(
                          color: Colors.green.shade600,
                          value: tP.toDouble(),
                          title: 'P\n$tP',
                          radius: 52,
                          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      if (tA > 0)
                        PieChartSectionData(
                          color: Colors.deepOrange.shade600,
                          value: tA.toDouble(),
                          title: 'A\n$tA',
                          radius: 52,
                          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      if (tR > 0)
                        PieChartSectionData(
                          color: Colors.amber.shade800,
                          value: tR.toDouble(),
                          title: 'R\n$tR',
                          radius: 52,
                          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      if (tJ > 0)
                        PieChartSectionData(
                          color: cs.tertiary,
                          value: tJ.toDouble(),
                          title: 'J\n$tJ',
                          radius: 52,
                          titleStyle: TextStyle(color: cs.onTertiary, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _LegendDot(color: Colors.green.shade600, label: 'Présent'),
            _LegendDot(color: Colors.deepOrange.shade600, label: 'Absent'),
            _LegendDot(color: Colors.amber.shade800, label: 'Retard'),
            _LegendDot(color: cs.tertiary, label: 'Justifié'),
          ],
        ),
        const SizedBox(height: 28),
        Text('Histogramme par module', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: () {
                double m = 1;
                for (final x in modules) {
                  final mx = [x.nbPresent, x.nbAbsent, x.nbRetard, x.nbJustifie].reduce((a, b) => a > b ? a : b).toDouble();
                  if (mx > m) m = mx;
                }
                return math.max(4.0, m * 1.15);
              }(),
              barTouchData: BarTouchData(enabled: true),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    getTitlesWidget: (v, m) {
                      final i = v.toInt();
                      if (i < 0 || i >= modules.length) return const SizedBox.shrink();
                      final name = modules[i].nomModule;
                      final short = name.length > 8 ? '${name.substring(0, 7)}…' : name;
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(short, style: const TextStyle(fontSize: 10)),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(show: true, drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              barGroups: [
                for (var i = 0; i < modules.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 4,
                    barRods: [
                      BarChartRodData(toY: modules[i].nbPresent.toDouble(), color: Colors.green.shade600, width: 8),
                      BarChartRodData(toY: modules[i].nbAbsent.toDouble(), color: Colors.deepOrange.shade600, width: 8),
                      BarChartRodData(toY: modules[i].nbRetard.toDouble(), color: Colors.amber.shade800, width: 8),
                      BarChartRodData(toY: modules[i].nbJustifie.toDouble(), color: cs.tertiary, width: 8),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        ...modules.map(
          (m) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(m.nomModule, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${m.nbSeances} séance(s) · ${m.nbPresences} pointage(s) · taux ${m.tauxPresencePct.toStringAsFixed(1)} %',
              ),
              trailing: Text('${m.tauxPresencePct.toStringAsFixed(0)}%', style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
        ),
      ],
    );
  }
}

/// Courbe des taux de présence (top 12 étudiants du filtre courant).
class _EtudiantsTauxLineChart extends StatelessWidget {
  const _EtudiantsTauxLineChart({required this.etudiants});

  final List<EtudiantStatsProfDto> etudiants;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sorted = [...etudiants]..sort((a, b) => b.tauxPresencePct.compareTo(a.tauxPresencePct));
    final top = sorted.take(12).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Courbe des taux (top ${top.length})',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: 100,
              gridData: FlGridData(show: true, drawVerticalLine: false),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (v, m) {
                      final i = v.toInt();
                      if (i < 0 || i >= top.length) return const SizedBox.shrink();
                      final n = top[i].prenom;
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          n.length > 4 ? '${n.substring(0, 3)}…' : n,
                          style: const TextStyle(fontSize: 9),
                        ),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  color: cs.primary,
                  barWidth: 3,
                  dotData: FlDotData(show: true),
                  spots: [
                    for (var i = 0; i < top.length; i++) FlSpot(i.toDouble(), top[i].tauxPresencePct),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _EtudiantsPanel extends StatelessWidget {
  const _EtudiantsPanel({
    required this.etudiants,
    required this.modules,
    required this.filtreModuleId,
    required this.onFiltreChanged,
  });

  final List<EtudiantStatsProfDto> etudiants;
  final List<ModuleStatsProfDto> modules;
  final int? filtreModuleId;
  final ValueChanged<int?> onFiltreChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Taux de présence par étudiant (vos cours)',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Filtrez par module pour voir les stats sur une matière précise.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int?>(
          key: ValueKey(filtreModuleId),
          initialValue: filtreModuleId,
          decoration: const InputDecoration(
            labelText: 'Module',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Tous les modules')),
            ...modules.map((m) => DropdownMenuItem<int?>(value: m.idModule, child: Text(m.nomModule))),
          ],
          onChanged: onFiltreChanged,
        ),
        const SizedBox(height: 20),
        if (etudiants.isNotEmpty) _EtudiantsTauxLineChart(etudiants: etudiants),
        if (etudiants.isNotEmpty) const SizedBox(height: 20),
        if (etudiants.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(child: Text('Aucun étudiant avec présence enregistrée.', style: TextStyle(color: cs.onSurfaceVariant))),
          )
        else
          ...etudiants.map(
            (e) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: cs.primaryContainer,
                  child: Text(
                    e.prenom.isNotEmpty ? e.prenom[0].toUpperCase() : '?',
                    style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700),
                  ),
                ),
                title: Text('${e.prenom} ${e.nom}', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('P ${e.nbPresent} · A ${e.nbAbsent} · R ${e.nbRetard} · J ${e.nbJustifie} · ${e.nbPresences} pointages'),
                trailing: Chip(
                  label: Text('${e.tauxPresencePct.toStringAsFixed(0)}%'),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
