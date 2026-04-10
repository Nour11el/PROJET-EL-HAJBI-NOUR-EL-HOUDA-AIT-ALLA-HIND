import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';

class ModulesPage extends ConsumerStatefulWidget {
  const ModulesPage({super.key});

  @override
  ConsumerState<ModulesPage> createState() => _ModulesPageState();
}

class _ModulesPageState extends ConsumerState<ModulesPage> {
  final _search = TextEditingController();
  List<ModuleDto> _items = [];
  List<FiliereDto> _filieres = [];
  int? _filiereFilter;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final ds = ref.read(remoteDataSourceProvider);
      _filieres = await ds.filieres();
    } catch (_) {}
    await _load();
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
      _items = await remote.modules(
        q: _search.text.trim().isEmpty ? null : _search.text.trim(),
        idFiliere: _filiereFilter,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({ModuleDto? m}) async {
    final ds = ref.read(remoteDataSourceProvider);
    if (_filieres.isEmpty) {
      try {
        _filieres = await ds.filieres();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        return;
      }
    }
    if (!mounted) return;
    final ctrl = TextEditingController(text: m?.nomModule ?? '');
    var selFil = m?.idFiliere ?? _filiereFilter ?? (_filieres.isNotEmpty ? _filieres.first.idFiliere : 1);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(m == null ? 'Nouveau module' : 'Modifier module'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int>(
                  value: selFil,
                  decoration: const InputDecoration(labelText: 'Filière'),
                  items: _filieres
                      .map((f) => DropdownMenuItem(value: f.idFiliere, child: Text(f.nomFiliere)))
                      .toList(),
                  onChanged: (v) => setLocal(() => selFil = v ?? selFil),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(labelText: 'Nom du module'),
                  autofocus: true,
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
    final remote = ref.read(remoteDataSourceProvider);
    try {
      if (m == null) {
        await remote.createModule(ctrl.text.trim(), idFiliere: selFil);
      } else {
        await remote.updateModule(m.idModule, ctrl.text.trim(), idFiliere: selFil);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enregistré')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete(ModuleDto m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Supprimer le module « ${m.nomModule} » ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Non')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Oui')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(remoteDataSourceProvider).deleteModule(m.idModule);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supprimé')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  (IconData, Color, Color) _styleFor(ModuleDto m) {
    final n = m.nomModule.toLowerCase();
    if (n.contains('cyber') || n.contains('sécur') || n.contains('secur')) {
      return (Icons.shield_rounded, const Color(0xFF0F766E), const Color(0xFFCCFBF1));
    }
    if (n.contains('web') || n.contains('développement') || n.contains('developpement') || n.contains('mobile')) {
      return (Icons.code_rounded, const Color(0xFF2563EB), const Color(0xFFDBEAFE));
    }
    if (n.contains('crypt') || n.contains('donnée') || n.contains('donnee')) {
      return (Icons.lock_rounded, const Color(0xFF7C3AED), const Color(0xFFEDE9FE));
    }
    if (n.contains('intelligence') || n.contains('ia') || n.contains('ai')) {
      return (Icons.psychology_rounded, const Color(0xFFDB2777), const Color(0xFFFCE7F3));
    }
    if (n.contains('réseau') || n.contains('reseau') || n.contains('admin')) {
      return (Icons.hub_rounded, const Color(0xFFEA580C), const Color(0xFFFFEDD5));
    }
    if (n.contains('béton') || n.contains('beton') || n.contains('génie')) {
      return (Icons.architecture_rounded, const Color(0xFF57534E), const Color(0xFFF5F5F4));
    }
    if (n.contains('compta') || n.contains('gestion')) {
      return (Icons.account_balance_rounded, const Color(0xFF059669), const Color(0xFFD1FAE5));
    }
    return (Icons.menu_book_rounded, const Color(0xFF4F46E5), const Color(0xFFE5E7EB));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Module'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [cs.surfaceContainerHighest.withValues(alpha: 0.35), cs.surface],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_filieres.isNotEmpty)
                    DropdownButtonFormField<int?>(
                      value: _filiereFilter,
                      decoration: InputDecoration(
                        labelText: 'Filtrer par filière',
                        filled: true,
                        fillColor: cs.surface,
                        prefixIcon: Icon(Icons.filter_alt_outlined, color: cs.primary),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Toutes les filières')),
                        ..._filieres.map((f) => DropdownMenuItem(value: f.idFiliere, child: Text(f.nomFiliere))),
                      ],
                      onChanged: (v) {
                        setState(() => _filiereFilter = v);
                        _load();
                      },
                    ),
                  if (_filieres.isNotEmpty) const SizedBox(height: 10),
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Rechercher un module…',
                      prefixIcon: Icon(Icons.search_rounded, color: cs.primary),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _search.clear();
                          _load();
                        },
                      ),
                      filled: true,
                      fillColor: cs.surface,
                    ),
                    onSubmitted: (_) => _load(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
                      : _items.isEmpty
                          ? const Center(child: Text('Aucun module'))
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                              itemCount: _items.length,
                              itemBuilder: (context, i) {
                                final m = _items[i];
                                final (icon, accent, bg) = _styleFor(m);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Material(
                                    elevation: 0,
                                    borderRadius: BorderRadius.circular(20),
                                    color: bg,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () => _openForm(m: m),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.85),
                                                borderRadius: BorderRadius.circular(16),
                                              ),
                                              child: Icon(icon, color: accent, size: 28),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    m.nomModule,
                                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                          fontWeight: FontWeight.w700,
                                                          color: const Color(0xFF1E293B),
                                                        ),
                                                  ),
                                                  if (m.nomFiliere != null)
                                                    Text(
                                                      m.nomFiliere!,
                                                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                                            color: accent,
                                                            fontWeight: FontWeight.w600,
                                                          ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              icon: Icon(Icons.edit_rounded, color: accent),
                                              onPressed: () => _openForm(m: m),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline_rounded),
                                              color: Colors.red.shade700,
                                              onPressed: () => _delete(m),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
