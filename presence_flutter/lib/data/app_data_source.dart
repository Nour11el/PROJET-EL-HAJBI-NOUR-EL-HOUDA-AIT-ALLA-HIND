import '../shared/models/models.dart';

/// Contrat commun : API HTTP ou base SQLite locale.
abstract class AppDataSource {
  Future<DashboardStatsDto> dashboardStats();

  Future<List<FiliereDto>> filieres({String? q});
  Future<FiliereDto> createFiliere(String nom);
  Future<FiliereDto> updateFiliere(int id, String nom);
  Future<void> deleteFiliere(int id);

  Future<List<ModuleDto>> modules({String? q, int? idFiliere});
  Future<ModuleDto> createModule(String nom, {required int idFiliere});
  Future<ModuleDto> updateModule(int id, String nom, {int? idFiliere});
  Future<void> deleteModule(int id);

  Future<List<ProfesseurDto>> professeurs({String? q});
  Future<ProfesseurDto> createProfesseur({required String nom, required String prenom, required String email});
  Future<ProfesseurDto> updateProfesseur({required int id, String? nom, String? prenom, String? email});
  Future<void> deleteProfesseur(int id);

  Future<List<EtudiantDto>> etudiants({String? q, int? idFiliere});
  Future<EtudiantDto> createEtudiant({required String nom, required String prenom, required int idFiliere});
  Future<EtudiantDto> updateEtudiant({required int id, String? nom, String? prenom, int? idFiliere});
  Future<void> deleteEtudiant(int id);

  Future<List<SeanceDto>> seances({
    String? dateDebut,
    String? dateFin,
    int? idFiliere,
    int? idModule,
    int? idProf,
  });
  Future<SeanceDto> createSeance({
    required String dateSeance,
    required String heureDebut,
    required String heureFin,
    required int idProf,
    required int idModule,
    required int idFiliere,
  });
  Future<SeanceDto> updateSeance({
    required int id,
    String? dateSeance,
    String? heureDebut,
    String? heureFin,
    int? idProf,
    int? idModule,
    int? idFiliere,
  });
  Future<void> deleteSeance(int id);
  Future<SeanceDto> seance(int id);

  Future<List<PresenceDto>> presencesBySeance(int idSeance);
  Future<List<PresenceDto>> presencesByEtudiant(int idEtudiant);
  Future<List<PresenceDto>> bulkPresences(int idSeance, List<Map<String, dynamic>> items);
  Future<PresenceDto> updatePresence(int id, {required String statut, String? commentaire});

  Future<EtudiantPresenceStatsDto> statsEtudiant(int id);
  Future<List<FiliereStatsDto>> statsFilieres();
  Future<List<ModuleStatsDto>> statsModules();
  Future<PeriodStatsDto> statsPeriode({required String debut, required String fin});

  /// Portail professeur : séances du prof connecté.
  Future<List<SeanceDto>> mesSeancesProf();

  /// Liste des étudiants avec jeton QR profil (affichage côté prof).
  Future<List<EtudiantQrDto>> profEtudiantsAvecQr();

  /// Infos étudiant après scan du QR (jeton signé, sans login requis côté API).
  Future<EtudiantPublicScanDto> etudiantInfosParQrToken(String token);

  /// Historique date / module / statut (QR public, sans login).
  Future<List<PresenceLigneDto>> etudiantPresencesParQrToken(String token);

  /// Portail étudiant : présences de l’étudiant connecté.
  Future<List<PresenceDto>> mesPresencesEtudiant();

  Future<EtudiantStatsMiniDto> etudiantStatsMini();

  /// Bloc d’accueil (filière, modules, professeurs de la filière).
  Future<EtudiantAccueilDto> etudiantAccueilInfos();

  /// Répartition des présences par module (étudiant connecté).
  Future<List<ModuleStatsEtudiantDto>> etudiantStatsParModule();

  /// Statistiques agrégées par module (professeur connecté).
  Future<List<ModuleStatsProfDto>> profStatsParModule();

  /// Statistiques par étudiant sur les séances du prof (`idModule` optionnel).
  Future<List<EtudiantStatsProfDto>> profStatsEtudiants({int? idModule});
}
