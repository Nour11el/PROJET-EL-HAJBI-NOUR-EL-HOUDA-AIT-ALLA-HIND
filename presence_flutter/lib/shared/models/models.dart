import '../../core/utils/text_encoding.dart';

/// DTO alignés sur les schémas Pydantic du backend.

class UserInfo {
  UserInfo({
    required this.idUtilisateur,
    required this.email,
    this.nomComplet,
    required this.role,
    this.idProf,
    this.idEtudiant,
  });
  final int idUtilisateur;
  final String email;
  final String? nomComplet;
  final String role;
  final int? idProf;
  final int? idEtudiant;

  factory UserInfo.fromJson(Map<String, dynamic> j) => UserInfo(
        idUtilisateur: j['id_utilisateur'] as int,
        email: j['email'] as String,
        nomComplet: j['nom_complet'] != null ? fixLikelyMojibake(j['nom_complet'] as String) : null,
        role: j['role'] as String,
        idProf: j['id_prof'] as int?,
        idEtudiant: j['id_etudiant'] as int?,
      );
}

/// Réponse API `/prof/seances/{id}/qr`
class QrTokenDto {
  QrTokenDto({required this.token, required this.expiresAt});
  final String token;
  final int expiresAt;

  factory QrTokenDto.fromJson(Map<String, dynamic> j) => QrTokenDto(
        token: j['token'] as String,
        expiresAt: j['expires_at'] as int,
      );
}

/// `/prof/etudiants-qr`
class EtudiantQrDto {
  EtudiantQrDto({
    required this.idEtudiant,
    required this.nom,
    required this.prenom,
    this.nomFiliere,
    required this.token,
    required this.expiresAt,
    this.nbPresencesEnregistrees = 0,
    this.nbPresent = 0,
    this.nbAbsent = 0,
    this.nbRetard = 0,
    this.nbJustifie = 0,
    this.tauxPresencePct = 0,
  });
  final int idEtudiant;
  final String nom;
  final String prenom;
  final String? nomFiliere;
  final String token;
  final int expiresAt;
  final int nbPresencesEnregistrees;
  final int nbPresent;
  final int nbAbsent;
  final int nbRetard;
  final int nbJustifie;
  final double tauxPresencePct;

  factory EtudiantQrDto.fromJson(Map<String, dynamic> j) => EtudiantQrDto(
        idEtudiant: j['id_etudiant'] as int,
        nom: fixLikelyMojibake(j['nom'] as String),
        prenom: fixLikelyMojibake(j['prenom'] as String),
        nomFiliere: j['nom_filiere'] != null ? fixLikelyMojibake(j['nom_filiere'] as String) : null,
        token: j['token'] as String,
        expiresAt: j['expires_at'] as int,
        nbPresencesEnregistrees: j['nb_presences_enregistrees'] as int? ?? 0,
        nbPresent: j['nb_present'] as int? ?? 0,
        nbAbsent: j['nb_absent'] as int? ?? 0,
        nbRetard: j['nb_retard'] as int? ?? 0,
        nbJustifie: j['nb_justifie'] as int? ?? 0,
        tauxPresencePct: (j['taux_presence_pct'] as num?)?.toDouble() ?? 0,
      );
}

/// `/public/etudiant-par-qr`
class EtudiantPublicScanDto {
  EtudiantPublicScanDto({
    required this.idEtudiant,
    required this.nom,
    required this.prenom,
    this.nomFiliere,
    required this.nbPresencesEnregistrees,
    required this.nbPresent,
    required this.nbAbsent,
    required this.nbRetard,
    required this.nbJustifie,
    required this.tauxPresencePct,
  });
  final int idEtudiant;
  final String nom;
  final String prenom;
  final String? nomFiliere;
  final int nbPresencesEnregistrees;
  final int nbPresent;
  final int nbAbsent;
  final int nbRetard;
  final int nbJustifie;
  final double tauxPresencePct;

  factory EtudiantPublicScanDto.fromJson(Map<String, dynamic> j) => EtudiantPublicScanDto(
        idEtudiant: j['id_etudiant'] as int,
        nom: fixLikelyMojibake(j['nom'] as String),
        prenom: fixLikelyMojibake(j['prenom'] as String),
        nomFiliere: j['nom_filiere'] != null ? fixLikelyMojibake(j['nom_filiere'] as String) : null,
        nbPresencesEnregistrees: j['nb_presences_enregistrees'] as int,
        nbPresent: j['nb_present'] as int,
        nbAbsent: j['nb_absent'] as int,
        nbRetard: j['nb_retard'] as int,
        nbJustifie: j['nb_justifie'] as int,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

/// Stats par module pour l’étudiant connecté (`/etudiant/stats-par-module`)
class ModuleStatsEtudiantDto {
  ModuleStatsEtudiantDto({
    required this.idModule,
    required this.nomModule,
    required this.nbSeancesModuleFiliere,
    required this.nbPresencesEnregistrees,
    required this.nbPresent,
    required this.nbAbsent,
    required this.nbRetard,
    required this.nbJustifie,
    required this.tauxPresencePct,
  });
  final int idModule;
  final String nomModule;
  final int nbSeancesModuleFiliere;
  final int nbPresencesEnregistrees;
  final int nbPresent;
  final int nbAbsent;
  final int nbRetard;
  final int nbJustifie;
  final double tauxPresencePct;

  factory ModuleStatsEtudiantDto.fromJson(Map<String, dynamic> j) => ModuleStatsEtudiantDto(
        idModule: j['id_module'] as int,
        nomModule: fixLikelyMojibake(j['nom_module'] as String),
        nbSeancesModuleFiliere: j['nb_seances_module_filiere'] as int,
        nbPresencesEnregistrees: j['nb_presences_enregistrees'] as int,
        nbPresent: j['nb_present'] as int,
        nbAbsent: j['nb_absent'] as int,
        nbRetard: j['nb_retard'] as int,
        nbJustifie: j['nb_justifie'] as int,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

/// Stats par module pour le professeur (`/prof/stats-par-module`)
class ModuleStatsProfDto {
  ModuleStatsProfDto({
    required this.idModule,
    required this.nomModule,
    required this.nbSeances,
    required this.nbPresences,
    required this.nbPresent,
    required this.nbAbsent,
    required this.nbRetard,
    required this.nbJustifie,
    required this.tauxPresencePct,
  });
  final int idModule;
  final String nomModule;
  final int nbSeances;
  final int nbPresences;
  final int nbPresent;
  final int nbAbsent;
  final int nbRetard;
  final int nbJustifie;
  final double tauxPresencePct;

  factory ModuleStatsProfDto.fromJson(Map<String, dynamic> j) => ModuleStatsProfDto(
        idModule: j['id_module'] as int,
        nomModule: fixLikelyMojibake(j['nom_module'] as String),
        nbSeances: j['nb_seances'] as int,
        nbPresences: j['nb_presences'] as int,
        nbPresent: j['nb_present'] as int,
        nbAbsent: j['nb_absent'] as int,
        nbRetard: j['nb_retard'] as int,
        nbJustifie: j['nb_justifie'] as int,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

/// Stats par étudiant côté prof (`/prof/stats-etudiants`)
class EtudiantStatsProfDto {
  EtudiantStatsProfDto({
    required this.idEtudiant,
    required this.nom,
    required this.prenom,
    required this.nbPresent,
    required this.nbAbsent,
    required this.nbRetard,
    required this.nbJustifie,
    required this.nbPresences,
    required this.tauxPresencePct,
  });
  final int idEtudiant;
  final String nom;
  final String prenom;
  final int nbPresent;
  final int nbAbsent;
  final int nbRetard;
  final int nbJustifie;
  final int nbPresences;
  final double tauxPresencePct;

  factory EtudiantStatsProfDto.fromJson(Map<String, dynamic> j) => EtudiantStatsProfDto(
        idEtudiant: j['id_etudiant'] as int,
        nom: fixLikelyMojibake(j['nom'] as String),
        prenom: fixLikelyMojibake(j['prenom'] as String),
        nbPresent: j['nb_present'] as int,
        nbAbsent: j['nb_absent'] as int,
        nbRetard: j['nb_retard'] as int,
        nbJustifie: j['nb_justifie'] as int,
        nbPresences: j['nb_presences'] as int,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

/// Stats compactes étudiant (`/etudiant/stats-mini`)
class EtudiantStatsMiniDto {
  EtudiantStatsMiniDto({
    required this.totalSeances,
    required this.presents,
    required this.absents,
    required this.retards,
    required this.justifies,
  });
  final int totalSeances;
  final int presents;
  final int absents;
  final int retards;
  final int justifies;

  factory EtudiantStatsMiniDto.fromJson(Map<String, dynamic> j) => EtudiantStatsMiniDto(
        totalSeances: j['total_seances'] as int,
        presents: j['presents'] as int,
        absents: j['absents'] as int,
        retards: j['retards'] as int,
        justifies: j['justifies'] as int,
      );
}

/// `/etudiant/accueil-infos`
class ModuleResumeDto {
  ModuleResumeDto({required this.nomModule, required this.tauxPresencePct});
  final String nomModule;
  final double tauxPresencePct;

  factory ModuleResumeDto.fromJson(Map<String, dynamic> j) => ModuleResumeDto(
        nomModule: fixLikelyMojibake(j['nom_module'] as String),
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

class ProfesseurResumeDto {
  ProfesseurResumeDto({required this.nom, required this.prenom});
  final String nom;
  final String prenom;

  factory ProfesseurResumeDto.fromJson(Map<String, dynamic> j) => ProfesseurResumeDto(
        nom: fixLikelyMojibake(j['nom'] as String),
        prenom: fixLikelyMojibake(j['prenom'] as String),
      );
}

class EtudiantAccueilDto {
  EtudiantAccueilDto({
    required this.nom,
    required this.prenom,
    this.nomFiliere,
    required this.tauxPresencePct,
    required this.nbPresencesEnregistrees,
    required this.modules,
    required this.professeurs,
  });
  final String nom;
  final String prenom;
  final String? nomFiliere;
  final double tauxPresencePct;
  final int nbPresencesEnregistrees;
  final List<ModuleResumeDto> modules;
  final List<ProfesseurResumeDto> professeurs;

  factory EtudiantAccueilDto.fromJson(Map<String, dynamic> j) => EtudiantAccueilDto(
        nom: fixLikelyMojibake(j['nom'] as String),
        prenom: fixLikelyMojibake(j['prenom'] as String),
        nomFiliere: j['nom_filiere'] != null ? fixLikelyMojibake(j['nom_filiere'] as String) : null,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
        nbPresencesEnregistrees: j['nb_presences_enregistrees'] as int,
        modules: (j['modules'] as List<dynamic>)
            .map((e) => ModuleResumeDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        professeurs: (j['professeurs'] as List<dynamic>)
            .map((e) => ProfesseurResumeDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class FiliereDto {
  FiliereDto({required this.idFiliere, required this.nomFiliere});
  final int idFiliere;
  final String nomFiliere;

  factory FiliereDto.fromJson(Map<String, dynamic> j) =>
      FiliereDto(idFiliere: j['id_filiere'] as int, nomFiliere: fixLikelyMojibake(j['nom_filiere'] as String));
}

class ModuleDto {
  ModuleDto({required this.idModule, required this.nomModule, required this.idFiliere, this.nomFiliere});
  final int idModule;
  final String nomModule;
  final int idFiliere;
  final String? nomFiliere;

  factory ModuleDto.fromJson(Map<String, dynamic> j) => ModuleDto(
        idModule: j['id_module'] as int,
        nomModule: fixLikelyMojibake(j['nom_module'] as String),
        idFiliere: j['id_filiere'] as int? ?? 1,
        nomFiliere: j['nom_filiere'] != null ? fixLikelyMojibake(j['nom_filiere'] as String) : null,
      );
}

class ProfesseurDto {
  ProfesseurDto({required this.idProf, required this.nom, required this.prenom, required this.email});
  final int idProf;
  final String nom;
  final String prenom;
  final String email;

  factory ProfesseurDto.fromJson(Map<String, dynamic> j) => ProfesseurDto(
        idProf: j['id_prof'] as int,
        nom: fixLikelyMojibake(j['nom'] as String),
        prenom: fixLikelyMojibake(j['prenom'] as String),
        email: j['email'] as String,
      );
}

class EtudiantDto {
  EtudiantDto({
    required this.idEtudiant,
    required this.nom,
    required this.prenom,
    required this.idFiliere,
    this.nomFiliere,
  });
  final int idEtudiant;
  final String nom;
  final String prenom;
  final int idFiliere;
  final String? nomFiliere;

  factory EtudiantDto.fromJson(Map<String, dynamic> j) => EtudiantDto(
        idEtudiant: j['id_etudiant'] as int,
        nom: fixLikelyMojibake(j['nom'] as String),
        prenom: fixLikelyMojibake(j['prenom'] as String),
        idFiliere: j['id_filiere'] as int,
        nomFiliere: j['nom_filiere'] != null ? fixLikelyMojibake(j['nom_filiere'] as String) : null,
      );
}

class SeanceDto {
  SeanceDto({
    required this.idSeance,
    required this.dateSeance,
    required this.heureDebut,
    required this.heureFin,
    required this.idProf,
    required this.idModule,
    required this.idFiliere,
    this.profNom,
    this.profPrenom,
    this.nomModule,
    this.nomFiliere,
  });
  final int idSeance;
  final String dateSeance;
  final String heureDebut;
  final String heureFin;
  final int idProf;
  final int idModule;
  final int idFiliere;
  final String? profNom;
  final String? profPrenom;
  final String? nomModule;
  final String? nomFiliere;

  factory SeanceDto.fromJson(Map<String, dynamic> j) => SeanceDto(
        idSeance: j['id_seance'] as int,
        dateSeance: j['date_seance'] as String,
        heureDebut: j['heure_debut'] as String,
        heureFin: j['heure_fin'] as String,
        idProf: j['id_prof'] as int,
        idModule: j['id_module'] as int,
        idFiliere: j['id_filiere'] as int,
        profNom: j['prof_nom'] != null ? fixLikelyMojibake(j['prof_nom'] as String) : null,
        profPrenom: j['prof_prenom'] != null ? fixLikelyMojibake(j['prof_prenom'] as String) : null,
        nomModule: j['nom_module'] != null ? fixLikelyMojibake(j['nom_module'] as String) : null,
        nomFiliere: j['nom_filiere'] != null ? fixLikelyMojibake(j['nom_filiere'] as String) : null,
      );
}

class PresenceDto {
  PresenceDto({
    required this.idPresence,
    required this.idSeance,
    required this.idEtudiant,
    required this.statut,
    this.commentaire,
    this.etudiantNom,
    this.etudiantPrenom,
    this.dateSeance,
    this.nomModule,
  });
  final int idPresence;
  final int idSeance;
  final int idEtudiant;
  final String statut;
  final String? commentaire;
  final String? etudiantNom;
  final String? etudiantPrenom;
  final String? dateSeance;
  final String? nomModule;

  factory PresenceDto.fromJson(Map<String, dynamic> j) => PresenceDto(
        idPresence: j['id_presence'] as int,
        idSeance: j['id_seance'] as int,
        idEtudiant: j['id_etudiant'] as int,
        statut: j['statut'] as String,
        commentaire: j['commentaire'] != null ? fixLikelyMojibake(j['commentaire'] as String) : null,
        etudiantNom: j['etudiant_nom'] != null ? fixLikelyMojibake(j['etudiant_nom'] as String) : null,
        etudiantPrenom: j['etudiant_prenom'] != null ? fixLikelyMojibake(j['etudiant_prenom'] as String) : null,
        dateSeance: j['date_seance'] as String?,
        nomModule: j['nom_module'] != null ? fixLikelyMojibake(j['nom_module'] as String) : null,
      );
}

/// Ligne allégée (API publique `/public/etudiant-presences-par-qr`).
class PresenceLigneDto {
  PresenceLigneDto({required this.dateSeance, required this.nomModule, required this.statut});
  final String dateSeance;
  final String nomModule;
  final String statut;

  factory PresenceLigneDto.fromJson(Map<String, dynamic> j) => PresenceLigneDto(
        dateSeance: j['date_seance'] as String,
        nomModule: fixLikelyMojibake(j['nom_module'] as String),
        statut: j['statut'] as String,
      );

  factory PresenceLigneDto.fromPresenceDto(PresenceDto p) => PresenceLigneDto(
        dateSeance: p.dateSeance ?? '',
        nomModule: p.nomModule ?? '—',
        statut: p.statut,
      );
}

class DashboardStatsDto {
  DashboardStatsDto({
    required this.nbProfesseurs,
    required this.nbModules,
    required this.nbFilieres,
    required this.nbEtudiants,
    required this.nbSeances,
    required this.nbPresences,
  });
  final int nbProfesseurs;
  final int nbModules;
  final int nbFilieres;
  final int nbEtudiants;
  final int nbSeances;
  final int nbPresences;

  factory DashboardStatsDto.fromJson(Map<String, dynamic> j) => DashboardStatsDto(
        nbProfesseurs: j['nb_professeurs'] as int,
        nbModules: j['nb_modules'] as int,
        nbFilieres: j['nb_filieres'] as int,
        nbEtudiants: j['nb_etudiants'] as int,
        nbSeances: j['nb_seances'] as int,
        nbPresences: j['nb_presences'] as int,
      );
}

class EtudiantPresenceStatsDto {
  EtudiantPresenceStatsDto({
    required this.idEtudiant,
    required this.totalSeancesFiliere,
    required this.totalPresences,
    required this.nbPresent,
    required this.nbAbsent,
    required this.nbRetard,
    required this.nbJustifie,
    required this.tauxPresencePct,
  });
  final int idEtudiant;
  final int totalSeancesFiliere;
  final int totalPresences;
  final int nbPresent;
  final int nbAbsent;
  final int nbRetard;
  final int nbJustifie;
  final double tauxPresencePct;

  factory EtudiantPresenceStatsDto.fromJson(Map<String, dynamic> j) => EtudiantPresenceStatsDto(
        idEtudiant: j['id_etudiant'] as int,
        totalSeancesFiliere: j['total_seances_filiere'] as int,
        totalPresences: j['total_presences'] as int,
        nbPresent: j['nb_present'] as int,
        nbAbsent: j['nb_absent'] as int,
        nbRetard: j['nb_retard'] as int,
        nbJustifie: j['nb_justifie'] as int,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

class FiliereStatsDto {
  FiliereStatsDto({
    required this.idFiliere,
    required this.nomFiliere,
    required this.nbEtudiants,
    required this.nbSeances,
    required this.nbPresences,
    required this.tauxPresencePct,
  });
  final int idFiliere;
  final String nomFiliere;
  final int nbEtudiants;
  final int nbSeances;
  final int nbPresences;
  final double tauxPresencePct;

  factory FiliereStatsDto.fromJson(Map<String, dynamic> j) => FiliereStatsDto(
        idFiliere: j['id_filiere'] as int,
        nomFiliere: fixLikelyMojibake(j['nom_filiere'] as String),
        nbEtudiants: j['nb_etudiants'] as int,
        nbSeances: j['nb_seances'] as int,
        nbPresences: j['nb_presences'] as int,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

class ModuleStatsDto {
  ModuleStatsDto({
    required this.idModule,
    required this.nomModule,
    required this.nbSeances,
    required this.nbPresences,
    required this.tauxPresencePct,
  });
  final int idModule;
  final String nomModule;
  final int nbSeances;
  final int nbPresences;
  final double tauxPresencePct;

  factory ModuleStatsDto.fromJson(Map<String, dynamic> j) => ModuleStatsDto(
        idModule: j['id_module'] as int,
        nomModule: fixLikelyMojibake(j['nom_module'] as String),
        nbSeances: j['nb_seances'] as int,
        nbPresences: j['nb_presences'] as int,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

class PeriodStatsDto {
  PeriodStatsDto({
    required this.dateDebut,
    required this.dateFin,
    required this.nbSeances,
    required this.nbPresences,
    required this.tauxPresencePct,
  });
  final String dateDebut;
  final String dateFin;
  final int nbSeances;
  final int nbPresences;
  final double tauxPresencePct;

  factory PeriodStatsDto.fromJson(Map<String, dynamic> j) => PeriodStatsDto(
        dateDebut: j['date_debut'] as String,
        dateFin: j['date_fin'] as String,
        nbSeances: j['nb_seances'] as int,
        nbPresences: j['nb_presences'] as int,
        tauxPresencePct: (j['taux_presence_pct'] as num).toDouble(),
      );
}

const List<String> kStatutsPresence = ['Present', 'Absent', 'Retard', 'Justifie'];
