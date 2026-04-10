import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';

/// Regroupe les séances du professeur par module avec effectifs et accès rapide.
class ProfModulesPage extends ConsumerStatefulWidget {
  const ProfModulesPage({super.key});

  @override
  ConsumerState<ProfModulesPage> createState() => _ProfModulesPageState();
}

class _ProfModulesPageState extends ConsumerState<ProfModulesPage> {
  List<SeanceDto>? _seances;
  Object? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final list = await ref.read(appDataSourceProvider).mesSeancesProf();
      if (!mounted) return;
      setState(() => _seances = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _err = e);
    }
  }

  Map<int, List<SeanceDto>> _byModule(List<SeanceDto> list) {
    final m = <int, List<SeanceDto>>{};
    for (final s in list) {
      m.putIfAbsent(s.idModule, () => []).add(s);
    }
    return m;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_seances == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_err != null) {
      return Center(child: Text('$_err', style: TextStyle(color: cs.error)));
    }
    final grouped = _byModule(_seances!);
    final keys = grouped.keys.toList()..sort((a, b) {
        final na = _seances!.firstWhere((e) => e.idModule == a).nomModule ?? '';
        final nb = _seances!.firstWhere((e) => e.idModule == b).nomModule ?? '';
        return na.compareTo(nb);
      });
    final df = DateFormat.yMMMd('fr_FR');

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Vos modules et séances',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Vue consolidée par matière : nombre de séances et accès au détail d’émargement.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          ...keys.map((idMod) {
            final list = grouped[idMod]!;
            final nom = list.first.nomModule ?? 'Module $idMod';
            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: cs.primaryContainer,
                  child: Text('${list.length}', style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w800)),
                ),
                title: Text(nom, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${list.length} séance(s) planifiée(s)'),
                children: [
                  for (final s in list)
                    ListTile(
                      dense: true,
                      title: Text(
                        '${df.format(DateTime.parse(s.dateSeance))} · ${s.heureDebut.substring(0, 5)} – ${s.heureFin.substring(0, 5)}',
                      ),
                      subtitle: Text(s.nomFiliere ?? ''),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/prof/seance/${s.idSeance}'),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
