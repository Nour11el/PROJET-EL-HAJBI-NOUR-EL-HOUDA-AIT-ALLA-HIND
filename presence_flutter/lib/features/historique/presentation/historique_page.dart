import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/status_badge.dart';

class HistoriquePage extends ConsumerStatefulWidget {
  const HistoriquePage({super.key});

  @override
  ConsumerState<HistoriquePage> createState() => _HistoriquePageState();
}

class _HistoriquePageState extends ConsumerState<HistoriquePage> {
  List<EtudiantDto> _etudiants = [];
  EtudiantDto? _selected;
  EtudiantPresenceStatsDto? _stats;
  List<PresenceDto> _pres = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final r = ref.read(remoteDataSourceProvider);
      _etudiants = await r.etudiants();
      if (mounted) setState(() {});
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _load() async {
    if (_selected == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = ref.read(remoteDataSourceProvider);
      _stats = await r.statsEtudiant(_selected!.idEtudiant);
      _pres = await r.presencesByEtudiant(_selected!.idEtudiant);
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<EtudiantDto>(
                    value: _selected,
                    decoration: const InputDecoration(labelText: 'Étudiant'),
                    items: _etudiants
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text('${e.prenom} ${e.nom}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) async {
                      setState(() => _selected = v);
                      await _load();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(onPressed: _selected == null ? null : _load, child: const Text('Actualiser')),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
          if (_stats != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Synthèse', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text('Taux de présence : ${_stats!.tauxPresencePct} %'),
                      Text('Présences enregistrées : ${_stats!.totalPresences} / ${_stats!.totalSeancesFiliere} séances (filière)'),
                      Text('Présent : ${_stats!.nbPresent} · Absent : ${_stats!.nbAbsent} · Retard : ${_stats!.nbRetard} · Justifié : ${_stats!.nbJustifie}'),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: _pres.isEmpty
                ? const Center(child: Text('Sélectionnez un étudiant'))
                : ListView.builder(
                    itemCount: _pres.length,
                    itemBuilder: (context, i) {
                      final p = _pres[i];
                      final d = p.dateSeance != null ? DateFormat.yMMMd().format(DateTime.parse(p.dateSeance!)) : '';
                      return ListTile(
                        title: Text(p.nomModule ?? 'Module'),
                        subtitle: Text(d),
                        trailing: StatusBadge(statut: p.statut),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
