import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Ouvre (ou crée) la base SQLite avec le **même schéma relationnel** que PostgreSQL (filière, module, professeur, étudiant, séance, présence, utilisateur).
Future<Database> openAppDatabase() async {
  // Support directory : adapté au desktop ; le dossier peut ne pas exister (SQLite ne crée pas les parents → erreur 14).
  final dir = await getApplicationSupportDirectory();
  await Directory(dir.path).create(recursive: true);
  final path = p.join(dir.path, 'presence_etudiant.db');
  return openDatabase(
    path,
    version: 3,
    onConfigure: (db) async {
      await db.execute('PRAGMA foreign_keys = ON');
    },
    onCreate: (db, version) async {
      await _createSchema(db);
      await _seed(db);
    },
    onUpgrade: (db, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        await db.execute('ALTER TABLE utilisateur ADD COLUMN id_prof INTEGER');
        await db.execute('ALTER TABLE utilisateur ADD COLUMN id_etudiant INTEGER');
      }
      if (oldVersion < 3) {
        await db.execute('ALTER TABLE module ADD COLUMN id_filiere INTEGER REFERENCES filiere(id_filiere)');
        final mods = await db.query('module');
        for (final m in mods) {
          final idMod = m['id_module'] as int;
          final r = await db.rawQuery('SELECT id_filiere FROM seance WHERE id_module = ? LIMIT 1', [idMod]);
          final idFil =
              r.isNotEmpty ? r.first['id_filiere'] as int : (await db.query('filiere', limit: 1)).first['id_filiere'] as int;
          await db.update('module', {'id_filiere': idFil}, where: 'id_module = ?', whereArgs: [idMod]);
        }
      }
    },
  );
}

Future<void> _createSchema(Database db) async {
  await db.execute('''
    CREATE TABLE filiere (
      id_filiere INTEGER PRIMARY KEY AUTOINCREMENT,
      nom_filiere TEXT NOT NULL
    );
  ''');
  await db.execute('''
    CREATE TABLE module (
      id_module INTEGER PRIMARY KEY AUTOINCREMENT,
      nom_module TEXT NOT NULL,
      id_filiere INTEGER NOT NULL REFERENCES filiere(id_filiere)
    );
  ''');
  await db.execute('''
    CREATE TABLE professeur (
      id_prof INTEGER PRIMARY KEY AUTOINCREMENT,
      nom TEXT NOT NULL,
      prenom TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE
    );
  ''');
  await db.execute('''
    CREATE TABLE etudiant (
      id_etudiant INTEGER PRIMARY KEY AUTOINCREMENT,
      nom TEXT NOT NULL,
      prenom TEXT NOT NULL,
      id_filiere INTEGER NOT NULL REFERENCES filiere(id_filiere)
    );
  ''');
  await db.execute('''
    CREATE TABLE seance (
      id_seance INTEGER PRIMARY KEY AUTOINCREMENT,
      date_seance TEXT NOT NULL,
      heure_debut TEXT NOT NULL,
      heure_fin TEXT NOT NULL,
      id_prof INTEGER NOT NULL REFERENCES professeur(id_prof),
      id_module INTEGER NOT NULL REFERENCES module(id_module),
      id_filiere INTEGER NOT NULL REFERENCES filiere(id_filiere)
    );
  ''');
  await db.execute('''
    CREATE TABLE presence (
      id_presence INTEGER PRIMARY KEY AUTOINCREMENT,
      id_seance INTEGER NOT NULL REFERENCES seance(id_seance) ON DELETE CASCADE,
      id_etudiant INTEGER NOT NULL REFERENCES etudiant(id_etudiant) ON DELETE CASCADE,
      statut TEXT NOT NULL CHECK (statut IN ('Present','Absent','Retard','Justifie')),
      commentaire TEXT,
      UNIQUE(id_seance, id_etudiant)
    );
  ''');
  await db.execute('''
    CREATE TABLE utilisateur (
      id_utilisateur INTEGER PRIMARY KEY AUTOINCREMENT,
      email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      nom_complet TEXT,
      role TEXT NOT NULL DEFAULT 'admin',
      id_prof INTEGER,
      id_etudiant INTEGER
    );
  ''');
}

/// SHA256 — même logique que le login SQLite (comparaison simple).
const String kSeedPasswordSha256 = '3eb3fe66b31e3b4d10fa70b5cad49c7112294af6ae4e476a1c405155d45aa121';
const String kSeedProfPasswordSha256 = '2b780b5401d1dce22f0077b7772aca9761c87c4749398a2eb58c2ad3fe558ebc';
const String kSeedEtudPasswordSha256 = '8f0ca28e334cce1cf2703fb200deda322e2fa6e09c4db4de0de467b961829173';

Future<void> _seed(Database db) async {
  await db.insert('filiere', {'nom_filiere': 'Informatique'});
  await db.insert('filiere', {'nom_filiere': 'Génie Civil'});
  await db.insert('filiere', {'nom_filiere': 'Gestion'});

  await db.insert('module', {'nom_module': 'Programmation Web', 'id_filiere': 1});
  await db.insert('module', {'nom_module': 'Base de données', 'id_filiere': 1});
  await db.insert('module', {'nom_module': 'Réseaux', 'id_filiere': 1});
  await db.insert('module', {'nom_module': 'Béton armé', 'id_filiere': 2});
  await db.insert('module', {'nom_module': 'Comptabilité', 'id_filiere': 3});

  await db.insert('professeur', {'nom': 'Dupont', 'prenom': 'Jean', 'email': 'jean.dupont@gmail.com'});
  await db.insert('professeur', {'nom': 'Martin', 'prenom': 'Sophie', 'email': 'sophie.martin@gmail.com'});
  await db.insert('professeur', {'nom': 'Bernard', 'prenom': 'Paul', 'email': 'paul.bernard@gmail.com'});

  await db.insert('etudiant', {'nom': 'Leroy', 'prenom': 'Alice', 'id_filiere': 1});
  await db.insert('etudiant', {'nom': 'Petit', 'prenom': 'Bob', 'id_filiere': 1});
  await db.insert('etudiant', {'nom': 'Moreau', 'prenom': 'Clara', 'id_filiere': 1});
  await db.insert('etudiant', {'nom': 'Simon', 'prenom': 'David', 'id_filiere': 2});
  await db.insert('etudiant', {'nom': 'Laurent', 'prenom': 'Eva', 'id_filiere': 3});

  await db.insert('utilisateur', {
    'email': 'admin@gmail.com',
    'password_hash': kSeedPasswordSha256,
    'nom_complet': 'Administrateur',
    'role': 'admin',
  });
  await db.insert('utilisateur', {
    'email': 'jean.dupont@gmail.com',
    'password_hash': kSeedProfPasswordSha256,
    'nom_complet': 'Jean Dupont',
    'role': 'professeur',
    'id_prof': 1,
  });
  await db.insert('utilisateur', {
    'email': 'alice.leroy@gmail.com',
    'password_hash': kSeedEtudPasswordSha256,
    'nom_complet': 'Alice Leroy',
    'role': 'etudiant',
    'id_etudiant': 1,
  });

  final now = DateTime.now();
  String isoDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  String d(int days) => isoDate(now.subtract(Duration(days: days)));

  await db.insert('seance', {
    'date_seance': d(7),
    'heure_debut': '08:00:00',
    'heure_fin': '10:00:00',
    'id_prof': 1,
    'id_module': 1,
    'id_filiere': 1,
  });
  await db.insert('seance', {
    'date_seance': d(5),
    'heure_debut': '10:15:00',
    'heure_fin': '12:15:00',
    'id_prof': 1,
    'id_module': 2,
    'id_filiere': 1,
  });
  await db.insert('seance', {
    'date_seance': d(3),
    'heure_debut': '14:00:00',
    'heure_fin': '16:00:00',
    'id_prof': 2,
    'id_module': 3,
    'id_filiere': 1,
  });
  await db.insert('seance', {
    'date_seance':
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
    'heure_debut': '09:00:00',
    'heure_fin': '11:00:00',
    'id_prof': 3,
    'id_module': 4,
    'id_filiere': 2,
  });

  await db.insert('presence', {'id_seance': 1, 'id_etudiant': 1, 'statut': 'Present', 'commentaire': null});
  await db.insert('presence', {'id_seance': 1, 'id_etudiant': 2, 'statut': 'Retard', 'commentaire': 'Transport'});
  await db.insert('presence', {'id_seance': 1, 'id_etudiant': 3, 'statut': 'Absent', 'commentaire': null});
  await db.insert('presence', {'id_seance': 2, 'id_etudiant': 1, 'statut': 'Present', 'commentaire': null});
  await db.insert('presence', {'id_seance': 2, 'id_etudiant': 2, 'statut': 'Present', 'commentaire': null});
  await db.insert('presence', {'id_seance': 2, 'id_etudiant': 3, 'statut': 'Justifie', 'commentaire': 'Certificat médical'});
  await db.insert('presence', {'id_seance': 3, 'id_etudiant': 1, 'statut': 'Present', 'commentaire': null});
  await db.insert('presence', {'id_seance': 3, 'id_etudiant': 2, 'statut': 'Absent', 'commentaire': null});
  await db.insert('presence', {'id_seance': 3, 'id_etudiant': 3, 'statut': 'Present', 'commentaire': null});
  await db.insert('presence', {'id_seance': 4, 'id_etudiant': 4, 'statut': 'Present', 'commentaire': null});
}
