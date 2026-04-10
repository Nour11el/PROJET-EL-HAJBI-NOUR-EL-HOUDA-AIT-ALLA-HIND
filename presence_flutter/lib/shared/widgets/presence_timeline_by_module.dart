import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';

String _statutLibelle(String s) {
  switch (s) {
    case 'Present':
      return 'Présent';
    case 'Absent':
      return 'Absent';
    case 'Retard':
      return 'Retard';
    case 'Justifie':
      return 'Justifié';
    default:
      return s;
  }
}

Color _statutColor(BuildContext context, String s) {
  switch (s) {
    case 'Present':
      return Colors.green.shade700;
    case 'Absent':
      return Colors.deepOrange.shade700;
    case 'Retard':
      return Colors.amber.shade800;
    case 'Justifie':
      return Colors.indigo.shade700;
    default:
      return Theme.of(context).colorScheme.outline;
  }
}

/// Présences regroupées par module, triées par date (plus récent en premier).
class PresenceTimelineByModule extends StatelessWidget {
  const PresenceTimelineByModule({super.key, required this.lignes, this.title = 'Modules et présences par date'});

  final List<PresenceLigneDto> lignes;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (lignes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Aucune présence enregistrée pour le moment.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
    }
    final df = DateFormat.yMMMd('fr_FR');
    final byModule = <String, List<PresenceLigneDto>>{};
    for (final l in lignes) {
      final k = l.nomModule.isEmpty ? '—' : l.nomModule;
      byModule.putIfAbsent(k, () => []).add(l);
    }
    final keys = byModule.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    for (final k in keys) {
      byModule[k]!.sort((a, b) {
        final da = DateTime.tryParse(a.dateSeance) ?? DateTime(1970);
        final db = DateTime.tryParse(b.dateSeance) ?? DateTime(1970);
        return db.compareTo(da);
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...keys.map((module) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              initiallyExpanded: false,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              collapsedBackgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
              title: Text(module, style: const TextStyle(fontWeight: FontWeight.w700)),
              children: [
                for (final l in byModule[module]!)
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.event_rounded, size: 20, color: _statutColor(context, l.statut)),
                    title: Text(
                      l.dateSeance.isNotEmpty ? df.format(DateTime.parse(l.dateSeance)) : '—',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(_statutLibelle(l.statut)),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
