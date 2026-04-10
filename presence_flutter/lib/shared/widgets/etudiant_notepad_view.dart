import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';

String _libelleStatut(String s) {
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

/// Texte brut type « bloc-notes » : lisible partout, copiable.
String buildEtudiantNotepadPlain({
  required String prenom,
  required String nom,
  String? filiere,
  required int nbPresencesEnregistrees,
  required int nbPresent,
  required int nbAbsent,
  required int nbRetard,
  required int nbJustifie,
  required double tauxPresencePct,
  required List<PresenceLigneDto> lignes,
  String? qrValideJusquaLine,
}) {
  final buf = StringBuffer();
  buf.writeln('PRÉSENCE ÉTUDIANT (lecture seule)');
  buf.writeln('=================================');
  buf.writeln('');
  buf.writeln('Nom : $prenom $nom');
  if (filiere != null && filiere.isNotEmpty) {
    buf.writeln('Filière : $filiere');
  }
  buf.writeln('');
  buf.writeln('Présences enregistrées : $nbPresencesEnregistrees');
  buf.writeln('Présent : $nbPresent  |  Absent : $nbAbsent  |  Retard : $nbRetard  |  Justifié : $nbJustifie');
  buf.writeln('Taux global : ${tauxPresencePct.toStringAsFixed(1)} %');
  buf.writeln('');
  buf.writeln('--- Détail par date et module ---');
  buf.writeln('');
  if (lignes.isEmpty) {
    buf.writeln('(aucune ligne de présence)');
  } else {
    final df = DateFormat.yMMMd('fr_FR');
    final sorted = List<PresenceLigneDto>.from(lignes)..sort((a, b) {
      final da = DateTime.tryParse(a.dateSeance) ?? DateTime(1970);
      final db = DateTime.tryParse(b.dateSeance) ?? DateTime(1970);
      return db.compareTo(da);
    });
    for (final l in sorted) {
      final parsed = l.dateSeance.isNotEmpty ? DateTime.tryParse(l.dateSeance) : null;
      final d = parsed != null ? df.format(parsed) : (l.dateSeance.isEmpty ? '—' : l.dateSeance);
      final mod = l.nomModule.isEmpty ? '—' : l.nomModule;
      buf.writeln('$d  |  $mod  |  ${_libelleStatut(l.statut)}');
    }
  }
  if (qrValideJusquaLine != null && qrValideJusquaLine.isNotEmpty) {
    buf.writeln('');
    buf.writeln(qrValideJusquaLine);
  }
  buf.writeln('');
  buf.writeln('— Présence Étudiants —');
  return buf.toString();
}

/// Affichage type carnet / bloc-notes (fond crème, texte sélectionnable).
class EtudiantNotepadView extends StatelessWidget {
  const EtudiantNotepadView({
    super.key,
    required this.text,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 22),
    this.borderRadius = 12,
  });

  final String text;
  final EdgeInsets padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1A1A1A);
    const accent = Color(0xFF0F766E);
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final fontSize = w >= 600 ? 14.0 : (w >= 400 ? 13.0 : 12.5);
        final lineHeight = 1.5;
        // Pas de Row + stretch ici : dans un scroll vertical la hauteur est infinie (assertion).
        return Material(
          color: Colors.transparent,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF5),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: const Color(0xFFE0D8C8)),
              boxShadow: const [
                BoxShadow(color: Color(0x18000000), blurRadius: 16, offset: Offset(0, 6)),
                BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 1)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF5),
                  border: Border(
                    left: BorderSide(width: 5, color: accent.withValues(alpha: 0.85)),
                  ),
                ),
                padding: padding,
                child: SelectableText(
                  text,
                  style: GoogleFonts.robotoMono(
                    fontSize: fontSize,
                    height: lineHeight,
                    color: ink,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
