import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/pdf/attendance_pdf.dart';
import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/status_badge.dart';

class ProfSeanceDetailPage extends ConsumerStatefulWidget {
  const ProfSeanceDetailPage({super.key, required this.idSeance});

  final int idSeance;

  @override
  ConsumerState<ProfSeanceDetailPage> createState() => _ProfSeanceDetailPageState();
}

class _ProfSeanceDetailPageState extends ConsumerState<ProfSeanceDetailPage> {
  List<PresenceDto>? _presences;
  SeanceDto? _seance;
  List<EtudiantDto> _etudiants = [];
  final Map<int, String> _statuts = {};
  final Map<int, TextEditingController> _commentCtrls = {};
  Object? _err;
  bool _loading = true;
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
      _err = null;
    });
    final ds = ref.read(appDataSourceProvider);
    try {
      final seance = await ds.seance(widget.idSeance);
      final pres = await ds.presencesBySeance(widget.idSeance);
      final etu = await ds.etudiants(idFiliere: seance.idFiliere);
      _statuts.clear();
      _resetCommentControllers();
      final byEt = {for (final p in pres) p.idEtudiant: p};
      for (final e in etu) {
        final p = byEt[e.idEtudiant];
        _statuts[e.idEtudiant] = p?.statut ?? 'Absent';
        _commentCtrls[e.idEtudiant] = TextEditingController(text: p?.commentaire ?? '');
      }
      if (!mounted) return;
      setState(() {
        _seance = seance;
        _presences = pres;
        _etudiants = etu;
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
      await ref.read(appDataSourceProvider).bulkPresences(widget.idSeance, items);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Présences enregistrées')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_err != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('$_err', textAlign: TextAlign.center, style: TextStyle(color: cs.error)),
        ),
      );
    }
    final s = _seance!;
    final df = DateFormat.yMMMEd('fr_FR');
    final pres = _presences ?? [];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : _save,
        icon: _saving
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.save_rounded),
        label: Text(_saving ? 'Enregistrement…' : 'Enregistrer l’émargement'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.nomModule ?? 'Séance',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '${df.format(DateTime.parse(s.dateSeance))} · ${s.heureDebut.substring(0, 5)} – ${s.heureFin.substring(0, 5)}',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
              ),
              Text('Filière : ${s.nomFiliere ?? '—'}', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 16),
              if (pres.isNotEmpty) ...[
                _ResumePresences(presences: pres),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonalIcon(
                    onPressed: () => printProfSeancePdf(seance: s, presences: pres),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Exporter PDF (émargement)'),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Card(
                elevation: 0,
                color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.edit_note_rounded, color: cs.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Feuille d’émargement',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pour chaque étudiant : statut (présent, absent, retard, justifié) et commentaire '
                        '(motif d’absence, lien vers justificatif, etc.).',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ..._etudiants.map((e) {
                final st = _statuts[e.idEtudiant] ?? 'Absent';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${e.prenom} ${e.nom}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                              ),
                            ),
                            StatusBadge(statut: st),
                          ],
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey('${e.idEtudiant}-$st'),
                          initialValue: st,
                          decoration: const InputDecoration(
                            labelText: 'Statut',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: kStatutsPresence.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _statuts[e.idEtudiant] = v);
                          },
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _commentCtrls[e.idEtudiant],
                          decoration: const InputDecoration(
                            labelText: 'Commentaire (absence, justificatif…)',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumePresences extends StatelessWidget {
  const _ResumePresences({required this.presences});

  final List<PresenceDto> presences;

  @override
  Widget build(BuildContext context) {
    var p = 0, a = 0, r = 0, j = 0;
    for (final x in presences) {
      switch (x.statut) {
        case 'Present':
          p++;
          break;
        case 'Absent':
          a++;
          break;
        case 'Retard':
          r++;
          break;
        case 'Justifie':
          j++;
          break;
      }
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Résumé', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            _Badge('Présent', p, Colors.green.shade700),
            _Badge('Absent', a, Colors.deepOrange.shade700),
            _Badge('Retard', r, Colors.amber.shade800),
            _Badge('Justifié', j, Theme.of(context).colorScheme.tertiary),
            Text('Total : ${presences.length}', style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.n, this.color);
  final String label;
  final int n;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(Icons.circle, size: 12, color: color),
      label: Text('$label : $n'),
      visualDensity: VisualDensity.compact,
    );
  }
}
