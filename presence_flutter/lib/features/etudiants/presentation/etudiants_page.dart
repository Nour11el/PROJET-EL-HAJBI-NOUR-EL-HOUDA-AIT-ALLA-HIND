import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/presence_timeline_by_module.dart';

class EtudiantsPage extends ConsumerStatefulWidget {
  const EtudiantsPage({super.key});

  @override
  ConsumerState<EtudiantsPage> createState() => _EtudiantsPageState();
}

class _EtudiantsPageState extends ConsumerState<EtudiantsPage> {
  final _search = TextEditingController();
  List<EtudiantDto> _items = [];
  List<FiliereDto> _filieres = [];
  int? _filterFiliere;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final remote = ref.read(remoteDataSourceProvider);
      _filieres = await remote.filieres();
      await _load();
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final remote = ref.read(remoteDataSourceProvider);
      _items = await remote.etudiants(
        q: _search.text.trim().isEmpty ? null : _search.text.trim(),
        idFiliere: _filterFiliere,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({EtudiantDto? e}) async {
    final nom = TextEditingController(text: e?.nom ?? '');
    final prenom = TextEditingController(text: e?.prenom ?? '');
    int? fid = e?.idFiliere ?? _filterFiliere ?? (_filieres.isNotEmpty ? _filieres.first.idFiliere : null);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(e == null ? 'Nouvel étudiant' : 'Modifier étudiant'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom'), autofocus: true),
                TextField(controller: prenom, decoration: const InputDecoration(labelText: 'Prénom')),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: fid,
                  items: _filieres
                      .map((f) => DropdownMenuItem(value: f.idFiliere, child: Text(f.nomFiliere)))
                      .toList(),
                  onChanged: (v) => setS(() => fid = v),
                  decoration: const InputDecoration(labelText: 'Filière'),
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
    if (ok != true || !mounted || fid == null) return;
    final idFiliere = fid!;
    final remote = ref.read(remoteDataSourceProvider);
    try {
      if (e == null) {
        await remote.createEtudiant(nom: nom.text.trim(), prenom: prenom.text.trim(), idFiliere: idFiliere);
      } else {
        await remote.updateEtudiant(id: e.idEtudiant, nom: nom.text.trim(), prenom: prenom.text.trim(), idFiliere: idFiliere);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enregistré')));
      await _load();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.toString())));
    }
  }

  Future<void> _openPresences(EtudiantDto e) async {
    List<PresenceLigneDto> lignes = [];
    try {
      final pres = await ref.read(remoteDataSourceProvider).presencesByEtudiant(e.idEtudiant);
      lignes = pres.map(PresenceLigneDto.fromPresenceDto).toList();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.75,
            minChildSize: 0.35,
            maxChildSize: 0.92,
            builder: (context, scroll) => SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${e.prenom} ${e.nom}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  if (e.nomFiliere != null) Text(e.nomFiliere!, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  PresenceTimelineByModule(lignes: lignes, title: 'Modules et présences par date'),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _delete(EtudiantDto e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Supprimer ${e.prenom} ${e.nom} ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Non')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Oui')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(remoteDataSourceProvider).deleteEtudiant(e.idEtudiant);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supprimé')));
      await _load();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _filieres.isEmpty ? null : () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Rechercher nom / prénom…',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          _load();
                        },
                      ),
                    ),
                    onSubmitted: (_) => _load(),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<int?>(
                  value: _filterFiliere,
                  hint: const Text('Filière'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('Toutes')),
                    ..._filieres.map((f) => DropdownMenuItem(value: f.idFiliere, child: Text(f.nomFiliere))),
                  ],
                  onChanged: (v) {
                    setState(() => _filterFiliere = v);
                    _load();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _items.isEmpty
                        ? const Center(child: Text('Aucun étudiant'))
                        : ListView.builder(
                            itemCount: _items.length,
                            itemBuilder: (context, i) {
                              final e = _items[i];
                              return ListTile(
                                title: Text('${e.prenom} ${e.nom}'),
                                subtitle: Text(e.nomFiliere ?? 'Filière #${e.idFiliere}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Présences par module',
                                      icon: const Icon(Icons.view_timeline_rounded),
                                      onPressed: () => _openPresences(e),
                                    ),
                                    IconButton(icon: const Icon(Icons.edit), onPressed: () => _openForm(e: e)),
                                    IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(e)),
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
