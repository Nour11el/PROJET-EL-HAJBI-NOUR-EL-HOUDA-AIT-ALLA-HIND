import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/presence_timeline_by_module.dart';

class EtuHistoriquePage extends ConsumerStatefulWidget {
  const EtuHistoriquePage({super.key});

  @override
  ConsumerState<EtuHistoriquePage> createState() => _EtuHistoriquePageState();
}

class _EtuHistoriquePageState extends ConsumerState<EtuHistoriquePage> {
  List<PresenceDto>? _list;
  Object? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final list = await ref.read(appDataSourceProvider).mesPresencesEtudiant();
      if (!mounted) return;
      setState(() => _list = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _err = e);
    }
  }

  Future<void> _copySummary(List<PresenceLigneDto> lignes) async {
    final buf = StringBuffer();
    for (final l in lignes) {
      buf.writeln('${l.dateSeance} · ${l.nomModule} · ${l.statut}');
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Résumé copié dans le presse-papiers')));
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: _list == null
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [Text('$_err', style: TextStyle(color: Theme.of(context).colorScheme.error))],
                )
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Historique',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (_list!.isNotEmpty)
                          IconButton(
                            tooltip: 'Copier le résumé',
                            icon: const Icon(Icons.copy_rounded),
                            onPressed: () {
                              final lignes = _list!.map(PresenceLigneDto.fromPresenceDto).toList();
                              _copySummary(lignes);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    PresenceTimelineByModule(
                      lignes: _list!.map(PresenceLigneDto.fromPresenceDto).toList(),
                      title: 'Modules et présences par date',
                    ),
                  ],
                ),
    );
  }
}
