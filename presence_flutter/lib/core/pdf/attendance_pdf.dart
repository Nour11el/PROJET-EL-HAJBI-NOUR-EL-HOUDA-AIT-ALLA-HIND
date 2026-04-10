import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../shared/models/models.dart';

Future<void> printEtudiantRapportPdf({
  required String nomEtudiant,
  required List<PresenceDto> presences,
  required List<ModuleStatsEtudiantDto> parModule,
  EtudiantPresenceStatsDto? statsGlobales,
}) async {
  final df = DateFormat('dd/MM/yyyy');
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (ctx) => [
        pw.Header(level: 0, child: pw.Text('Présence Étudiants — Relevé personnel')),
        pw.SizedBox(height: 8),
        pw.Text('Étudiant : $nomEtudiant', style: pw.TextStyle(fontSize: 12)),
        pw.SizedBox(height: 6),
        if (statsGlobales != null)
          pw.Text(
            'Taux global : ${statsGlobales.tauxPresencePct.toStringAsFixed(1)} % '
            '(Présent ${statsGlobales.nbPresent}, Absent ${statsGlobales.nbAbsent}, '
            'Retard ${statsGlobales.nbRetard}, Justifié ${statsGlobales.nbJustifie})',
            style: const pw.TextStyle(fontSize: 10),
          ),
        pw.SizedBox(height: 16),
        pw.Text('Par module', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headers: const ['Module', 'Séances (filière)', 'Prés.', 'Abs.', 'Ret.', 'Just.', 'Taux %'],
          data: parModule
              .map(
                (m) => [
                  m.nomModule,
                  '${m.nbSeancesModuleFiliere}',
                  '${m.nbPresent}',
                  '${m.nbAbsent}',
                  '${m.nbRetard}',
                  '${m.nbJustifie}',
                  m.tauxPresencePct.toStringAsFixed(1),
                ],
              )
              .toList(),
        ),
        pw.SizedBox(height: 20),
        pw.Text('Détail des présences', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headers: const ['Date', 'Module', 'Statut', 'Commentaire'],
          data: presences
              .map(
                (p) => [
                  p.dateSeance != null ? df.format(DateTime.parse(p.dateSeance!)) : '—',
                  p.nomModule ?? '—',
                  p.statut,
                  p.commentaire ?? '',
                ],
              )
              .toList(),
        ),
      ],
    ),
  );
  await Printing.layoutPdf(onLayout: (format) async => doc.save());
}

Future<void> printProfSeancePdf({
  required SeanceDto seance,
  required List<PresenceDto> presences,
}) async {
  final df = DateFormat('dd/MM/yyyy');
  final doc = pw.Document();
  var nP = 0, nA = 0, nR = 0, nJ = 0;
  for (final p in presences) {
    switch (p.statut) {
      case 'Present':
        nP++;
        break;
      case 'Absent':
        nA++;
        break;
      case 'Retard':
        nR++;
        break;
      case 'Justifie':
        nJ++;
        break;
    }
  }
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (ctx) => [
        pw.Header(level: 0, child: pw.Text('Feuille d\'émargement')),
        pw.SizedBox(height: 8),
        pw.Text('Module : ${seance.nomModule ?? '—'}', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
        pw.Text('Filière : ${seance.nomFiliere ?? '—'}'),
        pw.Text(
          'Date : ${df.format(DateTime.parse(seance.dateSeance))} '
          '· ${seance.heureDebut.substring(0, 5)} – ${seance.heureFin.substring(0, 5)}',
        ),
        pw.SizedBox(height: 8),
        pw.Text('Résumé : Présent $nP · Absent $nA · Retard $nR · Justifié $nJ · Total ${presences.length}'),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: const ['Nom', 'Prénom', 'Statut', 'Commentaire'],
          data: presences
              .map(
                (p) => [
                  p.etudiantNom ?? '—',
                  p.etudiantPrenom ?? '—',
                  p.statut,
                  p.commentaire ?? '',
                ],
              )
              .toList(),
        ),
      ],
    ),
  );
  await Printing.layoutPdf(onLayout: (format) async => doc.save());
}

/// Bilan statistiques professeur (modules + étudiants).
Future<void> printProfBilanStatsPdf({
  required List<ModuleStatsProfDto> parModule,
  required List<EtudiantStatsProfDto> parEtudiant,
}) async {
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (ctx) => [
        pw.Header(level: 0, child: pw.Text('Bilan présences — professeur')),
        pw.SizedBox(height: 12),
        pw.Text('Par module', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headers: const ['Module', 'Séances', 'Pointages', 'P', 'A', 'R', 'J', 'Taux %'],
          data: parModule
              .map(
                (m) => [
                  m.nomModule,
                  '${m.nbSeances}',
                  '${m.nbPresences}',
                  '${m.nbPresent}',
                  '${m.nbAbsent}',
                  '${m.nbRetard}',
                  '${m.nbJustifie}',
                  m.tauxPresencePct.toStringAsFixed(1),
                ],
              )
              .toList(),
        ),
        pw.SizedBox(height: 20),
        pw.Text('Par étudiant', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headers: const ['Nom', 'Prénom', 'Pointages', 'P', 'A', 'R', 'J', 'Taux %'],
          data: parEtudiant
              .map(
                (e) => [
                  e.nom,
                  e.prenom,
                  '${e.nbPresences}',
                  '${e.nbPresent}',
                  '${e.nbAbsent}',
                  '${e.nbRetard}',
                  '${e.nbJustifie}',
                  e.tauxPresencePct.toStringAsFixed(1),
                ],
              )
              .toList(),
        ),
      ],
    ),
  );
  await Printing.layoutPdf(onLayout: (format) async => doc.save());
}
