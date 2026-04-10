import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/status_badge.dart';

class PresenceSessionPage extends ConsumerStatefulWidget {
  const PresenceSessionPage({super.key, required this.idSeance});
  final int idSeance;

  @override
  ConsumerState<PresenceSessionPage> createState() => _PresenceSessionPageState();
}

class _PresenceSessionPageState extends ConsumerState<PresenceSessionPage> {
  SeanceDto? _seance;
  List<EtudiantDto> _etudiants = [];
  final Map<int, String> _statuts = {};
  final Map<int, TextEditingController> _commentCtrls = {};
  bool _loading = true;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _commentCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _resetCommentControllers() {
    for (final c in _commentCtrls.values) {
      c.dispose();
    }
    _commentCtrls.clear();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = ref.read(remoteDataSourceProvider);
      _seance = await r.seance(widget.idSeance);
      _etudiants = await r.etudiants(idFiliere: _seance!.idFiliere);
      final pres = await r.presencesBySeance(widget.idSeance);
      _statuts.clear();
      _resetCommentControllers();
      final byEt = {for (final p in pres) p.idEtudiant: p};
      for (final e in _etudiants) {
        final p = byEt[e.idEtudiant];
        _statuts[e.idEtudiant] = p?.statut ?? 'Absent';
        _commentCtrls[e.idEtudiant] = TextEditingController(text: p?.commentaire ?? '');
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final items = <Map<String, dynamic>>[];
      for (final e in _etudiants) {
        final t = _commentCtrls[e.idEtudiant]?.text.trim() ?? '';
        items.add({
          'id_etudiant': e.idEtudiant,
          'statut': _statuts[e.idEtudiant] ?? 'Absent',
          'commentaire': t.isEmpty ? null : t,
        });
      }
      await ref.read(remoteDataSourceProvider).bulkPresences(widget.idSeance, items);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Présences enregistrées')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _seance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Présences — séance'),
      ),
      floatingActionButton: _loading || s == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : s == null
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.nomModule ?? 'Module',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${s.dateSeance} · ${s.heureDebut} – ${s.heureFin}\n'
                                '${s.nomFiliere ?? ''} · ${s.profPrenom ?? ''} ${s.profNom ?? ''}',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: _etudiants.length,
                            itemBuilder: (context, i) {
                              final e = _etudiants[i];
                              final st = _statuts[e.idEtudiant] ?? 'Absent';
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${e.prenom} ${e.nom}',
                                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                                            ),
                                          ),
                                          StatusBadge(statut: st),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      DropdownButtonFormField<String>(
                                        value: st,
                                        decoration: const InputDecoration(labelText: 'Statut'),
                                        items: kStatutsPresence
                                            .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                                            .toList(),
                                        onChanged: (v) {
                                          if (v == null) return;
                                          setState(() => _statuts[e.idEtudiant] = v);
                                        },
                                      ),
                                      TextField(
                                        decoration: const InputDecoration(labelText: 'Commentaire (optionnel)'),
                                        controller: _commentCtrls[e.idEtudiant],
                                      ),
                                    ],
                                  ),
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
