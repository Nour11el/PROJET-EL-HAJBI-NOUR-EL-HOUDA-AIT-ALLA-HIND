import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/api_constants.dart';
import '../../core/qr/qr_token.dart';
import '../../core/utils/text_encoding.dart';
import '../app_data_source.dart';
import '../../shared/models/models.dart';

/// En SQLite, `module` est un mot réservé : les `UPDATE`/`DELETE` sans guillemets peuvent échouer.
const String _kModuleTableSql = '"module"';

/// Données locales : **même schéma** que PostgreSQL, sans serveur.
class SqliteAppDataSource implements AppDataSource {
  SqliteAppDataSource(this._db, this._prefs);
  final Database _db;
  final SharedPreferences _prefs;

  Future<int> _count(String table) async {
    final from = table == 'module' ? _kModuleTableSql : table;
    final r = await _db.rawQuery('SELECT COUNT(*) as c FROM $from');
    return Sqflite.firstIntValue(r) ?? 0;
  }

  @override
  Future<DashboardStatsDto> dashboardStats() async {
    return DashboardStatsDto(
      nbProfesseurs: await _count('professeur'),
      nbModules: await _count('module'),
      nbFilieres: await _count('filiere'),
      nbEtudiants: await _count('etudiant'),
      nbSeances: await _count('seance'),
      nbPresences: await _count('presence'),
    );
  }

  @override
  Future<List<FiliereDto>> filieres({String? q}) async {
    final rows = q != null && q.isNotEmpty
        ? await _db.query('filiere', where: 'nom_filiere LIKE ?', whereArgs: ['%$q%'], orderBy: 'nom_filiere')
        : await _db.query('filiere', orderBy: 'nom_filiere');
    return rows.map((m) => FiliereDto(idFiliere: m['id_filiere'] as int, nomFiliere: m['nom_filiere'] as String)).toList();
  }

  @override
  Future<FiliereDto> createFiliere(String nom) async {
    final id = await _db.insert('filiere', {'nom_filiere': nom});
    return FiliereDto(idFiliere: id, nomFiliere: nom);
  }

  @override
  Future<FiliereDto> updateFiliere(int id, String nom) async {
    final n = await _db.update('filiere', {'nom_filiere': nom}, where: 'id_filiere = ?', whereArgs: [id]);
    if (n == 0) {
      throw Exception('Filière introuvable.');
    }
    return FiliereDto(idFiliere: id, nomFiliere: nom);
  }

  @override
  Future<void> deleteFiliere(int id) async {
    await _db.transaction((txn) async {
      await txn.delete('seance', where: 'id_filiere = ?', whereArgs: [id]);
      await txn.rawDelete('DELETE FROM $_kModuleTableSql WHERE id_filiere = ?', [id]);
      await txn.delete('etudiant', where: 'id_filiere = ?', whereArgs: [id]);
      final n = await txn.delete('filiere', where: 'id_filiere = ?', whereArgs: [id]);
      if (n == 0) {
        throw Exception('Filière introuvable.');
      }
    });
  }

  @override
  Future<List<ModuleDto>> modules({String? q, int? idFiliere}) async {
    var sql = '''
      SELECT m.id_module, m.nom_module, m.id_filiere, f.nom_filiere AS nom_filiere
      FROM $_kModuleTableSql m
      JOIN filiere f ON m.id_filiere = f.id_filiere
      WHERE 1=1
    ''';
    final args = <Object?>[];
    if (q != null && q.isNotEmpty) {
      sql += ' AND m.nom_module LIKE ?';
      args.add('%$q%');
    }
    if (idFiliere != null) {
      sql += ' AND m.id_filiere = ?';
      args.add(idFiliere);
    }
    sql += ' ORDER BY m.nom_module';
    final rows = await _db.rawQuery(sql, args);
    return rows
        .map(
          (m) => ModuleDto(
            idModule: m['id_module'] as int,
            nomModule: m['nom_module'] as String,
            idFiliere: m['id_filiere'] as int,
            nomFiliere: m['nom_filiere'] as String?,
          ),
        )
        .toList();
  }

  @override
  Future<ModuleDto> createModule(String nom, {required int idFiliere}) async {
    final id = await _db.rawInsert(
      'INSERT INTO $_kModuleTableSql (nom_module, id_filiere) VALUES (?, ?)',
      [nom, idFiliere],
    );
    final f = await _db.query('filiere', where: 'id_filiere = ?', whereArgs: [idFiliere]);
    final nomFil = f.isNotEmpty ? f.first['nom_filiere'] as String? : null;
    return ModuleDto(idModule: id, nomModule: nom, idFiliere: idFiliere, nomFiliere: nomFil);
  }

  @override
  Future<ModuleDto> updateModule(int id, String nom, {int? idFiliere}) async {
    if (idFiliere != null) {
      final n = await _db.rawUpdate(
        'UPDATE $_kModuleTableSql SET nom_module = ?, id_filiere = ? WHERE id_module = ?',
        [nom, idFiliere, id],
      );
      if (n == 0) {
        throw Exception('Module introuvable.');
      }
    } else {
      final n = await _db.rawUpdate(
        'UPDATE $_kModuleTableSql SET nom_module = ? WHERE id_module = ?',
        [nom, id],
      );
      if (n == 0) {
        throw Exception('Module introuvable.');
      }
    }
    final rows = await _db.rawQuery(
      '''
      SELECT m.id_module, m.nom_module, m.id_filiere, f.nom_filiere AS nom_filiere
      FROM $_kModuleTableSql m JOIN filiere f ON m.id_filiere = f.id_filiere
      WHERE m.id_module = ?
      ''',
      [id],
    );
    final m = rows.first;
    return ModuleDto(
      idModule: m['id_module'] as int,
      nomModule: m['nom_module'] as String,
      idFiliere: m['id_filiere'] as int,
      nomFiliere: m['nom_filiere'] as String?,
    );
  }

  @override
  Future<void> deleteModule(int id) async {
    await _db.transaction((txn) async {
      await txn.delete('seance', where: 'id_module = ?', whereArgs: [id]);
      final n = await txn.rawDelete('DELETE FROM $_kModuleTableSql WHERE id_module = ?', [id]);
      if (n == 0) {
        throw Exception('Module introuvable.');
      }
    });
  }

  @override
  Future<List<ProfesseurDto>> professeurs({String? q}) async {
    List<Map<String, Object?>> rows;
    if (q != null && q.isNotEmpty) {
      final like = '%$q%';
      rows = await _db.rawQuery(
        'SELECT * FROM professeur WHERE nom LIKE ? OR prenom LIKE ? OR email LIKE ? ORDER BY nom, prenom',
        [like, like, like],
      );
    } else {
      rows = await _db.query('professeur', orderBy: 'nom, prenom');
    }
    return rows
        .map(
          (m) => ProfesseurDto(
            idProf: m['id_prof'] as int,
            nom: m['nom'] as String,
            prenom: m['prenom'] as String,
            email: m['email'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<ProfesseurDto> createProfesseur({required String nom, required String prenom, required String email}) async {
    final id = await _db.insert('professeur', {'nom': nom, 'prenom': prenom, 'email': email});
    return ProfesseurDto(idProf: id, nom: nom, prenom: prenom, email: email);
  }

  @override
  Future<ProfesseurDto> updateProfesseur({required int id, String? nom, String? prenom, String? email}) async {
    final map = <String, Object?>{};
    if (nom != null) map['nom'] = nom;
    if (prenom != null) map['prenom'] = prenom;
    if (email != null) map['email'] = email;
    if (map.isNotEmpty) await _db.update('professeur', map, where: 'id_prof = ?', whereArgs: [id]);
    final r = await _db.query('professeur', where: 'id_prof = ?', whereArgs: [id]);
    final m = r.first;
    return ProfesseurDto(
      idProf: m['id_prof'] as int,
      nom: m['nom'] as String,
      prenom: m['prenom'] as String,
      email: m['email'] as String,
    );
  }

  @override
  Future<void> deleteProfesseur(int id) async {
    await _db.transaction((txn) async {
      await txn.delete('seance', where: 'id_prof = ?', whereArgs: [id]);
      final n = await txn.delete('professeur', where: 'id_prof = ?', whereArgs: [id]);
      if (n == 0) {
        throw Exception('Professeur introuvable.');
      }
    });
  }

  @override
  Future<List<EtudiantDto>> etudiants({String? q, int? idFiliere}) async {
    var sql = '''
      SELECT e.id_etudiant, e.nom, e.prenom, e.id_filiere, f.nom_filiere as nom_filiere
      FROM etudiant e JOIN filiere f ON e.id_filiere = f.id_filiere WHERE 1=1
    ''';
    final args = <Object?>[];
    if (q != null && q.isNotEmpty) {
      sql += ' AND (e.nom LIKE ? OR e.prenom LIKE ?)';
      final like = '%$q%';
      args.addAll([like, like]);
    }
    if (idFiliere != null) {
      sql += ' AND e.id_filiere = ?';
      args.add(idFiliere);
    }
    sql += ' ORDER BY e.nom, e.prenom';
    final rows = await _db.rawQuery(sql, args);
    return rows
        .map(
          (m) => EtudiantDto(
            idEtudiant: m['id_etudiant'] as int,
            nom: m['nom'] as String,
            prenom: m['prenom'] as String,
            idFiliere: m['id_filiere'] as int,
            nomFiliere: m['nom_filiere'] as String?,
          ),
        )
        .toList();
  }

  @override
  Future<EtudiantDto> createEtudiant({required String nom, required String prenom, required int idFiliere}) async {
    final id = await _db.insert('etudiant', {'nom': nom, 'prenom': prenom, 'id_filiere': idFiliere});
    final f = await _db.query('filiere', where: 'id_filiere = ?', whereArgs: [idFiliere]);
    final nf = f.isEmpty ? null : f.first['nom_filiere'] as String?;
    return EtudiantDto(idEtudiant: id, nom: nom, prenom: prenom, idFiliere: idFiliere, nomFiliere: nf);
  }

  @override
  Future<EtudiantDto> updateEtudiant({required int id, String? nom, String? prenom, int? idFiliere}) async {
    final map = <String, Object?>{};
    if (nom != null) map['nom'] = nom;
    if (prenom != null) map['prenom'] = prenom;
    if (idFiliere != null) map['id_filiere'] = idFiliere;
    if (map.isNotEmpty) await _db.update('etudiant', map, where: 'id_etudiant = ?', whereArgs: [id]);
    final rows = await _db.rawQuery(
      '''
      SELECT e.id_etudiant, e.nom, e.prenom, e.id_filiere, f.nom_filiere as nom_filiere
      FROM etudiant e JOIN filiere f ON e.id_filiere = f.id_filiere WHERE e.id_etudiant = ?
      ''',
      [id],
    );
    final m = rows.first;
    return EtudiantDto(
      idEtudiant: m['id_etudiant'] as int,
      nom: m['nom'] as String,
      prenom: m['prenom'] as String,
      idFiliere: m['id_filiere'] as int,
      nomFiliere: m['nom_filiere'] as String?,
    );
  }

  @override
  Future<void> deleteEtudiant(int id) async {
    await _db.delete('etudiant', where: 'id_etudiant = ?', whereArgs: [id]);
  }

  Future<SeanceDto> _rowToSeance(Map<String, Object?> m) async {
    final idProf = m['id_prof'] as int;
    final idMod = m['id_module'] as int;
    final idFil = m['id_filiere'] as int;
    final pr = await _db.query('professeur', where: 'id_prof = ?', whereArgs: [idProf]);
    final mo = await _db.rawQuery('SELECT * FROM $_kModuleTableSql WHERE id_module = ?', [idMod]);
    final fi = await _db.query('filiere', where: 'id_filiere = ?', whereArgs: [idFil]);
    final p = pr.isNotEmpty ? pr.first : null;
    final mod = mo.isNotEmpty ? mo.first : null;
    final f = fi.isNotEmpty ? fi.first : null;
    return SeanceDto(
      idSeance: m['id_seance'] as int,
      dateSeance: m['date_seance'] as String,
      heureDebut: m['heure_debut'] as String,
      heureFin: m['heure_fin'] as String,
      idProf: idProf,
      idModule: idMod,
      idFiliere: idFil,
      profNom: p?['nom'] as String?,
      profPrenom: p?['prenom'] as String?,
      nomModule: mod?['nom_module'] as String?,
      nomFiliere: f?['nom_filiere'] as String?,
    );
  }

  @override
  Future<List<SeanceDto>> seances({
    String? dateDebut,
    String? dateFin,
    int? idFiliere,
    int? idModule,
    int? idProf,
  }) async {
    var sql = 'SELECT * FROM seance WHERE 1=1';
    final args = <Object?>[];
    if (dateDebut != null) {
      sql += ' AND date_seance >= ?';
      args.add(dateDebut);
    }
    if (dateFin != null) {
      sql += ' AND date_seance <= ?';
      args.add(dateFin);
    }
    if (idFiliere != null) {
      sql += ' AND id_filiere = ?';
      args.add(idFiliere);
    }
    if (idModule != null) {
      sql += ' AND id_module = ?';
      args.add(idModule);
    }
    if (idProf != null) {
      sql += ' AND id_prof = ?';
      args.add(idProf);
    }
    sql += ' ORDER BY date_seance DESC, heure_debut DESC';
    final rows = await _db.rawQuery(sql, args);
    final out = <SeanceDto>[];
    for (final m in rows) {
      out.add(await _rowToSeance(m));
    }
    return out;
  }

  @override
  Future<SeanceDto> createSeance({
    required String dateSeance,
    required String heureDebut,
    required String heureFin,
    required int idProf,
    required int idModule,
    required int idFiliere,
  }) async {
    final id = await _db.insert('seance', {
      'date_seance': dateSeance,
      'heure_debut': heureDebut,
      'heure_fin': heureFin,
      'id_prof': idProf,
      'id_module': idModule,
      'id_filiere': idFiliere,
    });
    final r = await _db.query('seance', where: 'id_seance = ?', whereArgs: [id]);
    return _rowToSeance(r.first);
  }

  @override
  Future<SeanceDto> updateSeance({
    required int id,
    String? dateSeance,
    String? heureDebut,
    String? heureFin,
    int? idProf,
    int? idModule,
    int? idFiliere,
  }) async {
    final map = <String, Object?>{};
    if (dateSeance != null) map['date_seance'] = dateSeance;
    if (heureDebut != null) map['heure_debut'] = heureDebut;
    if (heureFin != null) map['heure_fin'] = heureFin;
    if (idProf != null) map['id_prof'] = idProf;
    if (idModule != null) map['id_module'] = idModule;
    if (idFiliere != null) map['id_filiere'] = idFiliere;
    if (map.isNotEmpty) await _db.update('seance', map, where: 'id_seance = ?', whereArgs: [id]);
    final r = await _db.query('seance', where: 'id_seance = ?', whereArgs: [id]);
    return _rowToSeance(r.first);
  }

  @override
  Future<void> deleteSeance(int id) async {
    await _db.delete('seance', where: 'id_seance = ?', whereArgs: [id]);
  }

  @override
  Future<SeanceDto> seance(int id) async {
    final r = await _db.query('seance', where: 'id_seance = ?', whereArgs: [id]);
    return _rowToSeance(r.first);
  }

  Future<PresenceDto> _rowToPresence(Map<String, Object?> m) async {
    final idE = m['id_etudiant'] as int;
    final idS = m['id_seance'] as int;
    final et = await _db.query('etudiant', where: 'id_etudiant = ?', whereArgs: [idE]);
    final se = await _db.query('seance', where: 'id_seance = ?', whereArgs: [idS]);
    String? nomMod;
    if (se.isNotEmpty) {
      final mo = await _db.rawQuery(
        'SELECT * FROM $_kModuleTableSql WHERE id_module = ?',
        [se.first['id_module']],
      );
      nomMod = mo.isNotEmpty ? mo.first['nom_module'] as String? : null;
    }
    final e = et.isNotEmpty ? et.first : null;
    return PresenceDto(
      idPresence: m['id_presence'] as int,
      idSeance: idS,
      idEtudiant: idE,
      statut: m['statut'] as String,
      commentaire: m['commentaire'] as String?,
      etudiantNom: e?['nom'] as String?,
      etudiantPrenom: e?['prenom'] as String?,
      dateSeance: se.isNotEmpty ? se.first['date_seance'] as String? : null,
      nomModule: nomMod,
    );
  }

  @override
  Future<List<PresenceDto>> presencesBySeance(int idSeance) async {
    final rows = await _db.query('presence', where: 'id_seance = ?', whereArgs: [idSeance], orderBy: 'id_etudiant');
    final out = <PresenceDto>[];
    for (final m in rows) {
      out.add(await _rowToPresence(m));
    }
    return out;
  }

  @override
  Future<List<PresenceDto>> presencesByEtudiant(int idEtudiant) async {
    final rows = await _db.rawQuery(
      '''
      SELECT p.* FROM presence p
      JOIN seance s ON p.id_seance = s.id_seance
      WHERE p.id_etudiant = ?
      ORDER BY s.date_seance DESC
      ''',
      [idEtudiant],
    );
    final out = <PresenceDto>[];
    for (final m in rows) {
      out.add(await _rowToPresence(m));
    }
    return out;
  }

  @override
  Future<List<PresenceDto>> bulkPresences(int idSeance, List<Map<String, dynamic>> items) async {
    final se = await _db.query('seance', where: 'id_seance = ?', whereArgs: [idSeance]);
    if (se.isEmpty) throw Exception('Séance introuvable');
    final idFil = se.first['id_filiere'] as int;
    final etus = await _db.query('etudiant', where: 'id_filiere = ?', whereArgs: [idFil]);
    final allowed = etus.map((e) => e['id_etudiant'] as int).toSet();
    await _db.transaction((txn) async {
      for (final it in items) {
        final idE = it['id_etudiant'] as int;
        if (!allowed.contains(idE)) throw Exception("Étudiant hors filière");
        final st = it['statut'] as String;
        final com = it['commentaire'] as String?;
        final ex = await txn.query('presence', where: 'id_seance = ? AND id_etudiant = ?', whereArgs: [idSeance, idE]);
        if (ex.isEmpty) {
          await txn.insert('presence', {'id_seance': idSeance, 'id_etudiant': idE, 'statut': st, 'commentaire': com});
        } else {
          await txn.update(
            'presence',
            {'statut': st, 'commentaire': com},
            where: 'id_seance = ? AND id_etudiant = ?',
            whereArgs: [idSeance, idE],
          );
        }
      }
    });
    return presencesBySeance(idSeance);
  }

  @override
  Future<PresenceDto> updatePresence(int id, {required String statut, String? commentaire}) async {
    await _db.update('presence', {'statut': statut, 'commentaire': commentaire}, where: 'id_presence = ?', whereArgs: [id]);
    final r = await _db.query('presence', where: 'id_presence = ?', whereArgs: [id]);
    return _rowToPresence(r.first);
  }

  double _taux(int ok, int total) => total <= 0 ? 0.0 : (100.0 * ok / total);

  @override
  Future<EtudiantPresenceStatsDto> statsEtudiant(int id) async {
    final et = await _db.query('etudiant', where: 'id_etudiant = ?', whereArgs: [id]);
    if (et.isEmpty) throw Exception('Étudiant introuvable');
    final idFil = et.first['id_filiere'] as int;
    final totalSeances = Sqflite.firstIntValue(
          await _db.rawQuery('SELECT COUNT(*) FROM seance WHERE id_filiere = ?', [idFil]),
        ) ??
        0;
    final rows = await _db.rawQuery(
      'SELECT statut, COUNT(*) as c FROM presence WHERE id_etudiant = ? GROUP BY statut',
      [id],
    );
    var present = 0, absent = 0, retard = 0, justifie = 0;
    for (final r in rows) {
      final c = (r['c'] as int?) ?? 0;
      switch (r['statut'] as String) {
        case 'Present':
          present = c;
        case 'Absent':
          absent = c;
        case 'Retard':
          retard = c;
        case 'Justifie':
          justifie = c;
      }
    }
    final totalPres = present + absent + retard + justifie;
    final ok = present + retard + justifie;
    return EtudiantPresenceStatsDto(
      idEtudiant: id,
      totalSeancesFiliere: totalSeances,
      totalPresences: totalPres,
      nbPresent: present,
      nbAbsent: absent,
      nbRetard: retard,
      nbJustifie: justifie,
      tauxPresencePct: _taux(ok, totalPres),
    );
  }

  @override
  Future<List<FiliereStatsDto>> statsFilieres() async {
    final fils = await _db.query('filiere', orderBy: 'nom_filiere');
    final out = <FiliereStatsDto>[];
    for (final f in fils) {
      final id = f['id_filiere'] as int;
      final nbEtu = Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM etudiant WHERE id_filiere = ?', [id])) ?? 0;
      final nbSea = Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM seance WHERE id_filiere = ?', [id])) ?? 0;
      final nbPres = Sqflite.firstIntValue(
            await _db.rawQuery(
              '''
              SELECT COUNT(*) FROM presence p JOIN seance s ON p.id_seance = s.id_seance WHERE s.id_filiere = ?
              ''',
              [id],
            ),
          ) ??
          0;
      final nbOk = Sqflite.firstIntValue(
            await _db.rawQuery(
              '''
              SELECT COUNT(*) FROM presence p JOIN seance s ON p.id_seance = s.id_seance
              WHERE s.id_filiere = ? AND p.statut IN ('Present','Retard','Justifie')
              ''',
              [id],
            ),
          ) ??
          0;
      out.add(
        FiliereStatsDto(
          idFiliere: id,
          nomFiliere: f['nom_filiere'] as String,
          nbEtudiants: nbEtu,
          nbSeances: nbSea,
          nbPresences: nbPres,
          tauxPresencePct: _taux(nbOk, nbPres),
        ),
      );
    }
    return out;
  }

  @override
  Future<List<ModuleStatsDto>> statsModules() async {
    final mods = await _db.rawQuery('SELECT * FROM $_kModuleTableSql ORDER BY nom_module');
    final out = <ModuleStatsDto>[];
    for (final m in mods) {
      final id = m['id_module'] as int;
      final nbSea = Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM seance WHERE id_module = ?', [id])) ?? 0;
      final nbPres = Sqflite.firstIntValue(
            await _db.rawQuery(
              '''
              SELECT COUNT(*) FROM presence p JOIN seance s ON p.id_seance = s.id_seance WHERE s.id_module = ?
              ''',
              [id],
            ),
          ) ??
          0;
      final nbOk = Sqflite.firstIntValue(
            await _db.rawQuery(
              '''
              SELECT COUNT(*) FROM presence p JOIN seance s ON p.id_seance = s.id_seance
              WHERE s.id_module = ? AND p.statut IN ('Present','Retard','Justifie')
              ''',
              [id],
            ),
          ) ??
          0;
      out.add(
        ModuleStatsDto(
          idModule: id,
          nomModule: m['nom_module'] as String,
          nbSeances: nbSea,
          nbPresences: nbPres,
          tauxPresencePct: _taux(nbOk, nbPres),
        ),
      );
    }
    return out;
  }

  @override
  Future<PeriodStatsDto> statsPeriode({required String debut, required String fin}) async {
    final nbSea = Sqflite.firstIntValue(
          await _db.rawQuery('SELECT COUNT(*) FROM seance WHERE date_seance BETWEEN ? AND ?', [debut, fin]),
        ) ??
        0;
    final nbPres = Sqflite.firstIntValue(
          await _db.rawQuery(
            '''
            SELECT COUNT(*) FROM presence p JOIN seance s ON p.id_seance = s.id_seance
            WHERE s.date_seance BETWEEN ? AND ?
            ''',
            [debut, fin],
          ),
        ) ??
        0;
    final nbOk = Sqflite.firstIntValue(
          await _db.rawQuery(
            '''
            SELECT COUNT(*) FROM presence p JOIN seance s ON p.id_seance = s.id_seance
            WHERE s.date_seance BETWEEN ? AND ? AND p.statut IN ('Present','Retard','Justifie')
            ''',
            [debut, fin],
          ),
        ) ??
        0;
    return PeriodStatsDto(
      dateDebut: debut,
      dateFin: fin,
      nbSeances: nbSea,
      nbPresences: nbPres,
      tauxPresencePct: _taux(nbOk, nbPres),
    );
  }

  int? _currentUtilisateurId() => _prefs.getInt(kLocalUserIdKey);

  Future<int> _requireProfId() async {
    final uid = _currentUtilisateurId();
    if (uid == null) {
      throw Exception('Non connecté');
    }
    final u = await _db.query('utilisateur', columns: ['id_prof'], where: 'id_utilisateur = ?', whereArgs: [uid]);
    if (u.isEmpty || u.first['id_prof'] == null) {
      throw Exception('Compte professeur requis');
    }
    return u.first['id_prof'] as int;
  }

  Future<int> _requireEtudiantId() async {
    final uid = _currentUtilisateurId();
    if (uid == null) {
      throw Exception('Non connecté');
    }
    final u = await _db.query('utilisateur', columns: ['id_etudiant'], where: 'id_utilisateur = ?', whereArgs: [uid]);
    if (u.isEmpty || u.first['id_etudiant'] == null) {
      throw Exception('Compte étudiant requis');
    }
    return u.first['id_etudiant'] as int;
  }

  @override
  Future<List<SeanceDto>> mesSeancesProf() async {
    final idProf = await _requireProfId();
    return seances(idProf: idProf);
  }

  @override
  Future<List<EtudiantQrDto>> profEtudiantsAvecQr() async {
    await _requireProfId();
    final rows = await _db.query('etudiant', orderBy: 'nom, prenom');
    final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 365 * 24 * 3600;
    final out = <EtudiantQrDto>[];
    for (final r in rows) {
      final id = r['id_etudiant'] as int;
      final idFil = r['id_filiere'] as int;
      final fi = await _db.query('filiere', where: 'id_filiere = ?', whereArgs: [idFil]);
      final nomF = fi.isNotEmpty ? fi.first['nom_filiere'] as String? : null;
      final token = createEtudiantQrToken(id, kQrSigningSecret, ttlSeconds: 365 * 24 * 3600);
      final pr = await _db.rawQuery(
        'SELECT statut, COUNT(*) as c FROM presence WHERE id_etudiant = ? GROUP BY statut',
        [id],
      );
      var nbP = 0, nbA = 0, nbR = 0, nbJ = 0;
      for (final row in pr) {
        final st = row['statut'] as String;
        final c = (row['c'] as int?) ?? 0;
        if (st == 'Present') {
          nbP = c;
        } else if (st == 'Absent') {
          nbA = c;
        } else if (st == 'Retard') {
          nbR = c;
        } else if (st == 'Justifie') {
          nbJ = c;
        }
      }
      final total = nbP + nbA + nbR + nbJ;
      final nbOk = nbP + nbR + nbJ;
      final taux = total > 0 ? (100.0 * nbOk / total) : 0.0;
      out.add(
        EtudiantQrDto(
          idEtudiant: id,
          nom: fixLikelyMojibake(r['nom'] as String),
          prenom: fixLikelyMojibake(r['prenom'] as String),
          nomFiliere: nomF != null ? fixLikelyMojibake(nomF) : null,
          token: token,
          expiresAt: exp,
          nbPresencesEnregistrees: total,
          nbPresent: nbP,
          nbAbsent: nbA,
          nbRetard: nbR,
          nbJustifie: nbJ,
          tauxPresencePct: double.parse(taux.toStringAsFixed(2)),
        ),
      );
    }
    return out;
  }

  @override
  Future<EtudiantPublicScanDto> etudiantInfosParQrToken(String token) async {
    final (idEt, err) = verifyEtudiantQrToken(token, kQrSigningSecret);
    if (err != null || idEt == null) {
      throw Exception(err ?? 'Jeton invalide');
    }
    final et = await _db.query('etudiant', where: 'id_etudiant = ?', whereArgs: [idEt]);
    if (et.isEmpty) {
      throw Exception('Étudiant introuvable');
    }
    final e = et.first;
    final idFil = e['id_filiere'] as int;
    final fi = await _db.query('filiere', where: 'id_filiere = ?', whereArgs: [idFil]);
    final nomF = fi.isNotEmpty ? fi.first['nom_filiere'] as String? : null;
    final rows = await _db.rawQuery(
      'SELECT statut, COUNT(*) as c FROM presence WHERE id_etudiant = ? GROUP BY statut',
      [idEt],
    );
    var nbP = 0, nbA = 0, nbR = 0, nbJ = 0;
    for (final row in rows) {
      final st = row['statut'] as String;
      final c = (row['c'] as int?) ?? 0;
      switch (st) {
        case 'Present':
          nbP = c;
        case 'Absent':
          nbA = c;
        case 'Retard':
          nbR = c;
        case 'Justifie':
          nbJ = c;
      }
    }
    final total = nbP + nbA + nbR + nbJ;
    final nbOk = nbP + nbR + nbJ;
    final taux = total > 0 ? (100.0 * nbOk / total) : 0.0;
    return EtudiantPublicScanDto(
      idEtudiant: idEt,
      nom: fixLikelyMojibake(e['nom'] as String),
      prenom: fixLikelyMojibake(e['prenom'] as String),
      nomFiliere: nomF != null ? fixLikelyMojibake(nomF) : null,
      nbPresencesEnregistrees: total,
      nbPresent: nbP,
      nbAbsent: nbA,
      nbRetard: nbR,
      nbJustifie: nbJ,
      tauxPresencePct: double.parse(taux.toStringAsFixed(2)),
    );
  }

  @override
  Future<List<PresenceLigneDto>> etudiantPresencesParQrToken(String token) async {
    final (idEt, err) = verifyEtudiantQrToken(token, kQrSigningSecret);
    if (err != null || idEt == null) {
      throw Exception(err ?? 'Jeton invalide');
    }
    final rows = await presencesByEtudiant(idEt);
    return rows.map(PresenceLigneDto.fromPresenceDto).toList();
  }

  @override
  Future<List<PresenceDto>> mesPresencesEtudiant() async {
    final idEt = await _requireEtudiantId();
    return presencesByEtudiant(idEt);
  }

  @override
  Future<EtudiantAccueilDto> etudiantAccueilInfos() async {
    final idEt = await _requireEtudiantId();
    final et = await _db.query('etudiant', where: 'id_etudiant = ?', whereArgs: [idEt]);
    if (et.isEmpty) {
      throw Exception('Étudiant introuvable');
    }
    final e = et.first;
    final idFil = e['id_filiere'] as int;
    final fi = await _db.query('filiere', where: 'id_filiere = ?', whereArgs: [idFil]);
    final nomF = fi.isNotEmpty ? fi.first['nom_filiere'] as String? : null;
    final rows = await _db.rawQuery(
      'SELECT statut, COUNT(*) as c FROM presence WHERE id_etudiant = ? GROUP BY statut',
      [idEt],
    );
    var nbP = 0, nbA = 0, nbR = 0, nbJ = 0;
    for (final row in rows) {
      final st = row['statut'] as String;
      final c = (row['c'] as int?) ?? 0;
      if (st == 'Present') {
        nbP = c;
      } else if (st == 'Absent') {
        nbA = c;
      } else if (st == 'Retard') {
        nbR = c;
      } else if (st == 'Justifie') {
        nbJ = c;
      }
    }
    final total = nbP + nbA + nbR + nbJ;
    final nbOk = nbP + nbR + nbJ;
    final taux = total > 0 ? (100.0 * nbOk / total) : 0.0;
    final parMod = await etudiantStatsParModule();
    final modules = parMod
        .take(10)
        .map((m) => ModuleResumeDto(nomModule: m.nomModule, tauxPresencePct: m.tauxPresencePct))
        .toList();
    final profRows = await _db.rawQuery(
      '''
      SELECT DISTINCT p.nom, p.prenom FROM professeur p
      INNER JOIN seance s ON s.id_prof = p.id_prof
      WHERE s.id_filiere = ?
      ORDER BY p.nom, p.prenom
      ''',
      [idFil],
    );
    final professeurs = profRows
        .map(
          (r) => ProfesseurResumeDto(
            nom: fixLikelyMojibake(r['nom'] as String),
            prenom: fixLikelyMojibake(r['prenom'] as String),
          ),
        )
        .toList();
    return EtudiantAccueilDto(
      nom: fixLikelyMojibake(e['nom'] as String),
      prenom: fixLikelyMojibake(e['prenom'] as String),
      nomFiliere: nomF != null ? fixLikelyMojibake(nomF) : null,
      tauxPresencePct: double.parse(taux.toStringAsFixed(2)),
      nbPresencesEnregistrees: total,
      modules: modules,
      professeurs: professeurs,
    );
  }

  @override
  Future<EtudiantStatsMiniDto> etudiantStatsMini() async {
    final idEt = await _requireEtudiantId();
    final total = Sqflite.firstIntValue(
          await _db.rawQuery('SELECT COUNT(*) FROM presence WHERE id_etudiant = ?', [idEt]),
        ) ??
        0;
    Future<int> cnt(String st) async {
      return Sqflite.firstIntValue(
            await _db.rawQuery(
              'SELECT COUNT(*) FROM presence WHERE id_etudiant = ? AND statut = ?',
              [idEt, st],
            ),
          ) ??
          0;
    }
    return EtudiantStatsMiniDto(
      totalSeances: total,
      presents: await cnt('Present'),
      absents: await cnt('Absent'),
      retards: await cnt('Retard'),
      justifies: await cnt('Justifie'),
    );
  }

  @override
  Future<List<ModuleStatsEtudiantDto>> etudiantStatsParModule() async {
    final idEt = await _requireEtudiantId();
    final et = await _db.query('etudiant', where: 'id_etudiant = ?', whereArgs: [idEt]);
    if (et.isEmpty) {
      return [];
    }
    final idFil = et.first['id_filiere'] as int;
    final mods = await _db.rawQuery(
      '''
      SELECT m.id_module, m.nom_module, COUNT(s.id_seance) AS nb_sea
      FROM $_kModuleTableSql m
      JOIN seance s ON s.id_module = m.id_module AND s.id_filiere = ?
      GROUP BY m.id_module, m.nom_module
      ORDER BY m.nom_module
      ''',
      [idFil],
    );
    final out = <ModuleStatsEtudiantDto>[];
    for (final row in mods) {
      final idM = row['id_module'] as int;
      final nom = row['nom_module'] as String;
      final nbSeances = (row['nb_sea'] as int?) ?? 0;
      final rows = await _db.rawQuery(
        '''
        SELECT p.statut, COUNT(*) as c FROM presence p
        JOIN seance s ON p.id_seance = s.id_seance
        WHERE p.id_etudiant = ? AND s.id_module = ?
        GROUP BY p.statut
        ''',
        [idEt, idM],
      );
      var nbP = 0, nbA = 0, nbR = 0, nbJ = 0;
      for (final r in rows) {
        final st = r['statut'] as String;
        final c = (r['c'] as int?) ?? 0;
        if (st == 'Present') {
          nbP = c;
        } else if (st == 'Absent') {
          nbA = c;
        } else if (st == 'Retard') {
          nbR = c;
        } else if (st == 'Justifie') {
          nbJ = c;
        }
      }
      final total = nbP + nbA + nbR + nbJ;
      final nbOk = nbP + nbR + nbJ;
      final taux = total > 0 ? (100.0 * nbOk / total) : 0.0;
      out.add(
        ModuleStatsEtudiantDto(
          idModule: idM,
          nomModule: nom,
          nbSeancesModuleFiliere: nbSeances,
          nbPresencesEnregistrees: total,
          nbPresent: nbP,
          nbAbsent: nbA,
          nbRetard: nbR,
          nbJustifie: nbJ,
          tauxPresencePct: double.parse(taux.toStringAsFixed(2)),
        ),
      );
    }
    return out;
  }

  @override
  Future<List<ModuleStatsProfDto>> profStatsParModule() async {
    final idProf = await _requireProfId();
    final mods = await _db.rawQuery(
      '''
      SELECT m.id_module, m.nom_module, COUNT(DISTINCT s.id_seance) AS nb_sea
      FROM $_kModuleTableSql m
      JOIN seance s ON s.id_module = m.id_module AND s.id_prof = ?
      GROUP BY m.id_module, m.nom_module
      ORDER BY m.nom_module
      ''',
      [idProf],
    );
    final out = <ModuleStatsProfDto>[];
    for (final row in mods) {
      final idM = row['id_module'] as int;
      final nom = row['nom_module'] as String;
      final nbSeances = (row['nb_sea'] as int?) ?? 0;
      final rows = await _db.rawQuery(
        '''
        SELECT p.statut, COUNT(*) as c FROM presence p
        JOIN seance s ON p.id_seance = s.id_seance
        WHERE s.id_prof = ? AND s.id_module = ?
        GROUP BY p.statut
        ''',
        [idProf, idM],
      );
      var nbP = 0, nbA = 0, nbR = 0, nbJ = 0;
      for (final r in rows) {
        final st = r['statut'] as String;
        final c = (r['c'] as int?) ?? 0;
        if (st == 'Present') {
          nbP = c;
        } else if (st == 'Absent') {
          nbA = c;
        } else if (st == 'Retard') {
          nbR = c;
        } else if (st == 'Justifie') {
          nbJ = c;
        }
      }
      final total = nbP + nbA + nbR + nbJ;
      final nbOk = nbP + nbR + nbJ;
      final taux = total > 0 ? (100.0 * nbOk / total) : 0.0;
      out.add(
        ModuleStatsProfDto(
          idModule: idM,
          nomModule: nom,
          nbSeances: nbSeances,
          nbPresences: total,
          nbPresent: nbP,
          nbAbsent: nbA,
          nbRetard: nbR,
          nbJustifie: nbJ,
          tauxPresencePct: double.parse(taux.toStringAsFixed(2)),
        ),
      );
    }
    return out;
  }

  @override
  Future<List<EtudiantStatsProfDto>> profStatsEtudiants({int? idModule}) async {
    final idProf = await _requireProfId();
    final sql = StringBuffer('''
      SELECT e.id_etudiant, e.nom, e.prenom, p.statut, COUNT(*) as c
      FROM etudiant e
      JOIN presence p ON p.id_etudiant = e.id_etudiant
      JOIN seance s ON p.id_seance = s.id_seance
      WHERE s.id_prof = ?
    ''');
    final args = <Object?>[idProf];
    if (idModule != null) {
      sql.write(' AND s.id_module = ?');
      args.add(idModule);
    }
    sql.write(' GROUP BY e.id_etudiant, e.nom, e.prenom, p.statut ORDER BY e.nom, e.prenom');
    final qrows = await _db.rawQuery(sql.toString(), args);
    final agg = <int, Map<String, Object?>>{};
    for (final r in qrows) {
      final idE = r['id_etudiant'] as int;
      final nom = r['nom'] as String;
      final prenom = r['prenom'] as String;
      final st = r['statut'] as String;
      final c = (r['c'] as int?) ?? 0;
      agg.putIfAbsent(idE, () => {'nom': nom, 'prenom': prenom, 'Present': 0, 'Absent': 0, 'Retard': 0, 'Justifie': 0});
      agg[idE]![st] = c;
    }
    final out = <EtudiantStatsProfDto>[];
    for (final e in agg.entries) {
      final d = e.value;
      final nbP = d['Present'] as int;
      final nbA = d['Absent'] as int;
      final nbR = d['Retard'] as int;
      final nbJ = d['Justifie'] as int;
      final total = nbP + nbA + nbR + nbJ;
      final nbOk = nbP + nbR + nbJ;
      final taux = total > 0 ? (100.0 * nbOk / total) : 0.0;
      out.add(
        EtudiantStatsProfDto(
          idEtudiant: e.key,
          nom: d['nom']! as String,
          prenom: d['prenom']! as String,
          nbPresent: nbP,
          nbAbsent: nbA,
          nbRetard: nbR,
          nbJustifie: nbJ,
          nbPresences: total,
          tauxPresencePct: double.parse(taux.toStringAsFixed(2)),
        ),
      );
    }
    out.sort((a, b) => a.nom.compareTo(b.nom));
    return out;
  }
}
