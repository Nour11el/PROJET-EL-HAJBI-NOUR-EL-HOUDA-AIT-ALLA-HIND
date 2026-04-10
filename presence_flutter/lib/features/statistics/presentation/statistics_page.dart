import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/text_encoding.dart';
import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';

class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});

  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  List<FiliereStatsDto> _fil = [];
  List<ModuleStatsDto> _mod = [];
  PeriodStatsDto? _per;
  DateTime? _d1;
  DateTime? _d2;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _d1 = DateTime.now().subtract(const Duration(days: 30));
    _d2 = DateTime.now();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = ref.read(remoteDataSourceProvider);
      _fil = await r.statsFilieres();
      _mod = await r.statsModules();
      if (_d1 != null && _d2 != null) {
        _per = await r.statsPeriode(
          debut: DateFormat('yyyy-MM-dd').format(_d1!),
          fin: DateFormat('yyyy-MM-dd').format(_d2!),
        );
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(children: [Center(child: Text(_error!))])
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        'Statistiques',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 16),
                      if (_per != null)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _periodHeader(context),
                                const SizedBox(height: 8),
                                Text('Séances : ${_per!.nbSeances} · Présences : ${_per!.nbPresences}'),
                                Text('Taux global : ${_per!.tauxPresencePct} %'),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text('Par filière', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 220,
                        child: _fil.isEmpty
                            ? const Center(child: Text('Aucune donnée'))
                            : BarChart(
                                BarChartData(
                                  maxY: 100,
                                  groupsSpace: 12,
                                  titlesData: FlTitlesData(
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 40,
                                        getTitlesWidget: (v, meta) {
                                          final i = v.toInt();
                                          if (i < 0 || i >= _fil.length) return const SizedBox.shrink();
                                          return SideTitleWidget(
                                            axisSide: meta.axisSide,
                                            space: 4,
                                            child: Text(
                                              fixLikelyMojibake(_fil[i].nomFiliere),
                                              style: const TextStyle(fontSize: 10),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32)),
                                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  gridData: const FlGridData(show: true),
                                  barGroups: [
                                    for (var i = 0; i < _fil.length; i++)
                                      BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: _fil[i].tauxPresencePct,
                                            color: AppTheme.primary,
                                            width: 18,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                      ),
                      const SizedBox(height: 24),
                      Text('Par module', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 300,
                        child: _mod.isEmpty
                            ? const Center(child: Text('Aucune donnée'))
                            : BarChart(
                                BarChartData(
                                  maxY: 100,
                                  groupsSpace: _mod.length > 6 ? 4 : 10,
                                  titlesData: FlTitlesData(
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 92,
                                        getTitlesWidget: (v, meta) {
                                          final i = v.toInt();
                                          if (i < 0 || i >= _mod.length) return const SizedBox.shrink();
                                          return SideTitleWidget(
                                            axisSide: meta.axisSide,
                                            space: 2,
                                            angle: -math.pi / 5,
                                            child: SizedBox(
                                              width: 100,
                                              child: Text(
                                                fixLikelyMojibake(_mod[i].nomModule),
                                                style: const TextStyle(fontSize: 9),
                                                maxLines: 3,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32)),
                                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  gridData: const FlGridData(show: true),
                                  barGroups: [
                                    for (var i = 0; i < _mod.length; i++)
                                      BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: _mod[i].tauxPresencePct,
                                            color: AppTheme.secondary,
                                            width: _mod.length > 8 ? 12 : 18,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _periodHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _d1 ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (d != null) setState(() => _d1 = d);
            },
            child: Text(_d1 == null ? 'Début' : DateFormat.yMMMd().format(_d1!)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _d2 ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (d != null) setState(() => _d2 = d);
            },
            child: Text(_d2 == null ? 'Fin' : DateFormat.yMMMd().format(_d2!)),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(onPressed: _load, child: const Text('Appliquer')),
      ],
    );
  }
}
