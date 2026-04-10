import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';

class SeancesPage extends ConsumerStatefulWidget {
  const SeancesPage({super.key});

  @override
  ConsumerState<SeancesPage> createState() => _SeancesPageState();
}

class _SeancesPageState extends ConsumerState<SeancesPage> {
  List<SeanceDto> _items = [];
  List<FiliereDto> _filieres = [];
  List<ModuleDto> _modules = [];
  List<ProfesseurDto> _profs = [];
  DateTime? _d1;
  DateTime? _d2;
  int? _fFiliere;
  int? _fModule;
  int? _fProf;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final r = ref.read(remoteDataSourceProvider);
      _filieres = await r.filieres();
      _modules = await r.modules();
      _profs = await r.professeurs();
      await _load();
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  String? _fmtDate(DateTime? d) => d == null ? null : DateFormat('yyyy-MM-dd').format(d);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final remote = ref.read(remoteDataSourceProvider);
      _items = await remote.seances(
        dateDebut: _fmtDate(_d1),
        dateFin: _fmtDate(_d2),
        idFiliere: _fFiliere,
        idModule: _fModule,
        idProf: _fProf,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _timeFmt(String t) {
    if (t.length >= 5) return t.substring(0, 5);
    return t;
  }

  Future<void> _openForm({SeanceDto? s}) async {
    DateTime date = s != null ? DateTime.parse(s.dateSeance) : DateTime.now();
    TimeOfDay hd = const TimeOfDay(hour: 8, minute: 0);
    TimeOfDay hf = const TimeOfDay(hour: 10, minute: 0);
    if (s != null) {
      final p1 = s.heureDebut.split(':');
      final p2 = s.heureFin.split(':');
      hd = TimeOfDay(hour: int.parse(p1[0]), minute: int.parse(p1[1]));
      hf = TimeOfDay(hour: int.parse(p2[0]), minute: int.parse(p2[1]));
    }
    int? idProf = s?.idProf ?? (_profs.isNotEmpty ? _profs.first.idProf : null);
    int? idMod = s?.idModule ?? (_modules.isNotEmpty ? _modules.first.idModule : null);
    int? idFil = s?.idFiliere ?? (_filieres.isNotEmpty ? _filieres.first.idFiliere : null);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s == null ? 'Nouvelle séance' : 'Modifier séance'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('Date'),
                  subtitle: Text(DateFormat.yMMMd().format(date)),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (d != null) setS(() => date = d);
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: ListTile(
                        title: const Text('Début'),
                        subtitle: Text(hd.format(ctx)),
                        onTap: () async {
                          final t = await showTimePicker(context: ctx, initialTime: hd);
                          if (t != null) setS(() => hd = t);
                        },
                      ),
                    ),
                    Expanded(
                      child: ListTile(
                        title: const Text('Fin'),
                        subtitle: Text(hf.format(ctx)),
                        onTap: () async {
                          final t = await showTimePicker(context: ctx, initialTime: hf);
                          if (t != null) setS(() => hf = t);
                        },
                      ),
                    ),
                  ],
                ),
                DropdownButtonFormField<int>(
                  value: idProf,
                  decoration: const InputDecoration(labelText: 'Professeur'),
                  items: _profs
                      .map((p) => DropdownMenuItem(value: p.idProf, child: Text('${p.prenom} ${p.nom}')))
                      .toList(),
                  onChanged: (v) => setS(() => idProf = v),
                ),
                DropdownButtonFormField<int>(
                  value: idMod,
                  decoration: const InputDecoration(labelText: 'Module'),
                  items: _modules.map((m) => DropdownMenuItem(value: m.idModule, child: Text(m.nomModule))).toList(),
                  onChanged: (v) => setS(() => idMod = v),
                ),
                DropdownButtonFormField<int>(
                  value: idFil,
                  decoration: const InputDecoration(labelText: 'Filière'),
                  items: _filieres.map((f) => DropdownMenuItem(value: f.idFiliere, child: Text(f.nomFiliere))).toList(),
                  onChanged: (v) => setS(() => idFil = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enregistrer')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    if (idProf == null || idMod == null || idFil == null) return;
    final pid = idProf!;
    final mid = idMod!;
    final fid = idFil!;

    String tf(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';
    final ds = DateFormat('yyyy-MM-dd').format(date);

    final remote = ref.read(remoteDataSourceProvider);
    try {
      if (s == null) {
        await remote.createSeance(
          dateSeance: ds,
          heureDebut: tf(hd),
          heureFin: tf(hf),
          idProf: pid,
          idModule: mid,
          idFiliere: fid,
        );
      } else {
        await remote.updateSeance(
          id: s.idSeance,
          dateSeance: ds,
          heureDebut: tf(hd),
          heureFin: tf(hf),
          idProf: pid,
          idModule: mid,
          idFiliere: fid,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enregistré')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete(SeanceDto s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: const Text('Supprimer cette séance ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Non')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Oui')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(remoteDataSourceProvider).deleteSeance(s.idSeance);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supprimé')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: (_filieres.isEmpty || _modules.isEmpty || _profs.isEmpty) ? null : () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          ExpansionTile(
            title: const Text('Filtres'),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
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
                        child: Text(_d1 == null ? 'Date début' : DateFormat.yMMMd().format(_d1!)),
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
                        child: Text(_d2 == null ? 'Date fin' : DateFormat.yMMMd().format(_d2!)),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  children: [
                    DropdownButton<int?>(
                      value: _fFiliere,
                      hint: const Text('Filière'),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Toutes')),
                        ..._filieres.map((f) => DropdownMenuItem(value: f.idFiliere, child: Text(f.nomFiliere))),
                      ],
                      onChanged: (v) => setState(() => _fFiliere = v),
                    ),
                    DropdownButton<int?>(
                      value: _fModule,
                      hint: const Text('Module'),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Tous')),
                        ..._modules.map((m) => DropdownMenuItem(value: m.idModule, child: Text(m.nomModule))),
                      ],
                      onChanged: (v) => setState(() => _fModule = v),
                    ),
                    DropdownButton<int?>(
                      value: _fProf,
                      hint: const Text('Professeur'),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Tous')),
                        ..._profs.map((p) => DropdownMenuItem(value: p.idProf, child: Text('${p.prenom} ${p.nom}'))),
                      ],
                      onChanged: (v) => setState(() => _fProf = v),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _d1 = null;
                          _d2 = null;
                          _fFiliere = null;
                          _fModule = null;
                          _fProf = null;
                        });
                        _load();
                      },
                      child: const Text('Réinitialiser'),
                    ),
                    FilledButton(onPressed: _load, child: const Text('Appliquer')),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _items.isEmpty
                        ? const Center(child: Text('Aucune séance'))
                        : ListView.builder(
                            itemCount: _items.length,
                            itemBuilder: (context, i) {
                              final s = _items[i];
                              return ListTile(
                                title: Text(s.nomModule ?? 'Module #${s.idModule}'),
                                subtitle: Text(
                                  '${DateFormat.yMMMd().format(DateTime.parse(s.dateSeance))} · '
                                  '${_timeFmt(s.heureDebut)} – ${_timeFmt(s.heureFin)} · '
                                  '${s.nomFiliere ?? ''} · ${s.profPrenom ?? ''} ${s.profNom ?? ''}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.fact_check),
                                      tooltip: 'Présences',
                                      onPressed: () => context.go('/seances/${s.idSeance}/presences'),
                                    ),
                                    IconButton(icon: const Icon(Icons.edit), onPressed: () => _openForm(s: s)),
                                    IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(s)),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
