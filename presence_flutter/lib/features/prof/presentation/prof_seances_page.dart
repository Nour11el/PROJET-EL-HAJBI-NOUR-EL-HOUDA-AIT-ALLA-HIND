import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';

class ProfSeancesPage extends ConsumerStatefulWidget {
  const ProfSeancesPage({super.key});

  @override
  ConsumerState<ProfSeancesPage> createState() => _ProfSeancesPageState();
}

class _ProfSeancesPageState extends ConsumerState<ProfSeancesPage> {
  List<SeanceDto>? _list;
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
      setState(() => _list = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd('fr_FR');
    return RefreshIndicator(
      onRefresh: _load,
      child: _list == null
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text('$_err', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _list!.length,
                  itemBuilder: (context, i) {
                    final s = _list![i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.event_rounded, size: 32),
                        title: Text(s.nomModule ?? 'Module', style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${df.format(DateTime.parse(s.dateSeance))} · ${s.heureDebut.substring(0, 5)} – ${s.heureFin.substring(0, 5)}\n'
                          '${s.nomFiliere ?? ''}',
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/prof/seance/${s.idSeance}'),
                      ),
                    );
                  },
                ),
    );
  }
}
