import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';

class ProfHomePage extends ConsumerStatefulWidget {
  const ProfHomePage({super.key});

  @override
  ConsumerState<ProfHomePage> createState() => _ProfHomePageState();
}

class _ProfHomePageState extends ConsumerState<ProfHomePage> {
  List<SeanceDto>? _seances;
  Object? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _err = null;
      _seances = null;
    });
    try {
      final list = await ref.read(appDataSourceProvider).mesSeancesProf();
      if (!mounted) return;
      setState(() => _seances = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Vue d’ensemble',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.event_available_rounded,
                    label: 'Séances',
                    value: '${_seances?.length ?? '—'}',
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.badge_rounded,
                    label: 'QR élèves',
                    hint: 'Cartes étudiants',
                    color: cs.tertiary,
                    onTap: () => context.go('/prof/etudiants-qr'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                alignment: Alignment.centerLeft,
              ),
              onPressed: () => context.go('/prof/stats'),
              icon: const Icon(Icons.insights_rounded),
              label: const Text('Graphiques par module & par étudiant'),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Prochaines séances',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      onPressed: () => context.go('/prof/modules'),
                      icon: const Icon(Icons.menu_book_outlined, size: 18),
                      label: const Text('Modules'),
                    ),
                    TextButton.icon(
                      onPressed: () => context.go('/prof/seances'),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Séances'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_err != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('$_err', style: TextStyle(color: cs.error)),
                ),
              )
            else if (_seances == null)
              const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
            else if (_seances!.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Aucune séance à afficher. Les séances vous sont attribuées par l’administration.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              )
            else
              ..._seances!.take(5).map((s) => _SeanceTile(s: s, onOpen: () => context.push('/prof/seance/${s.idSeance}'))),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    this.value,
    this.hint,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? hint;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final inner = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          if (value != null)
            Text(value!, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          if (hint != null)
            Text(hint!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? inner
          : InkWell(onTap: onTap, child: inner),
    );
  }
}

class _SeanceTile extends StatelessWidget {
  const _SeanceTile({required this.s, required this.onOpen});

  final SeanceDto s;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd('fr_FR');
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(Icons.schedule_rounded, color: Theme.of(context).colorScheme.onPrimaryContainer),
        ),
        title: Text(s.nomModule ?? 'Module', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${df.format(DateTime.parse(s.dateSeance))} · ${s.heureDebut.substring(0, 5)}–${s.heureFin.substring(0, 5)}\n${s.nomFiliere ?? ''}'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onOpen,
      ),
    );
  }
}
