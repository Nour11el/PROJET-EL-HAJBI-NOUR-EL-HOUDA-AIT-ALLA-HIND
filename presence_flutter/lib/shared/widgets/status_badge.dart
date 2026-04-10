import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

Color statusColor(String statut) {
  switch (statut) {
    case 'Present':
      return const Color(0xFF0F766E);
    case 'Absent':
      return const Color(0xFFB91C1C);
    case 'Retard':
      return const Color(0xFFC2410C);
    case 'Justifie':
      return const Color(0xFF6D28D9);
    default:
      return AppTheme.secondary;
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.statut});
  final String statut;

  @override
  Widget build(BuildContext context) {
    final c = statusColor(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Text(
        statut,
        style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}
