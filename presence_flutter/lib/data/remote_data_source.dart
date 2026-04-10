import 'package:dio/dio.dart';

import 'app_data_source.dart';
import '../core/network/api_error.dart';
import '../shared/models/models.dart';

class RemoteDataSource implements AppDataSource {
  RemoteDataSource(this._dio);
  final Dio _dio;

  String _err(DioException e) {
    final d = e.response?.data;
    if (d is Map && d['detail'] != null) return d['detail'].toString();
    return e.message ?? 'Erreur réseau';
  }

  // --- Dashboard ---
  @override
  Future<DashboardStatsDto> dashboardStats() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/v1/stats/dashboard');
      return DashboardStatsDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  // --- Filières ---
  @override
  Future<List<FiliereDto>> filieres({String? q}) async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/filieres', queryParameters: {if (q != null && q.isNotEmpty) 'q': q});
      return (res.data ?? []).map((e) => FiliereDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<FiliereDto> createFiliere(String nom) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>('/api/v1/filieres', data: {'nom_filiere': nom});
      return FiliereDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<FiliereDto> updateFiliere(int id, String nom) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>('/api/v1/filieres/$id', data: {'nom_filiere': nom});
      return FiliereDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<void> deleteFiliere(int id) async {
    try {
      await _dio.delete('/api/v1/filieres/$id');
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  // --- Modules ---
  @override
  Future<List<ModuleDto>> modules({String? q, int? idFiliere}) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/api/v1/modules',
        queryParameters: {
          if (q != null && q.isNotEmpty) 'q': q,
          if (idFiliere != null) 'id_filiere': idFiliere,
        },
      );
      return (res.data ?? []).map((e) => ModuleDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<ModuleDto> createModule(String nom, {required int idFiliere}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/v1/modules',
        data: {'nom_module': nom, 'id_filiere': idFiliere},
      );
      return ModuleDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<ModuleDto> updateModule(int id, String nom, {int? idFiliere}) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/modules/$id',
        data: {
          'nom_module': nom,
          if (idFiliere != null) 'id_filiere': idFiliere,
        },
      );
      return ModuleDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<void> deleteModule(int id) async {
    try {
      await _dio.delete('/api/v1/modules/$id');
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  // --- Professeurs ---
  @override
  Future<List<ProfesseurDto>> professeurs({String? q}) async {
    try {
      final res =
          await _dio.get<List<dynamic>>('/api/v1/professeurs', queryParameters: {if (q != null && q.isNotEmpty) 'q': q});
      return (res.data ?? []).map((e) => ProfesseurDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<ProfesseurDto> createProfesseur({required String nom, required String prenom, required String email}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/v1/professeurs',
        data: {'nom': nom, 'prenom': prenom, 'email': email},
      );
      return ProfesseurDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<ProfesseurDto> updateProfesseur({
    required int id,
    String? nom,
    String? prenom,
    String? email,
  }) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/professeurs/$id',
        data: {
          if (nom != null) 'nom': nom,
          if (prenom != null) 'prenom': prenom,
          if (email != null) 'email': email,
        },
      );
      return ProfesseurDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<void> deleteProfesseur(int id) async {
    try {
      await _dio.delete('/api/v1/professeurs/$id');
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  // --- Étudiants ---
  @override
  Future<List<EtudiantDto>> etudiants({String? q, int? idFiliere}) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/api/v1/etudiants',
        queryParameters: {
          if (q != null && q.isNotEmpty) 'q': q,
          if (idFiliere != null) 'id_filiere': idFiliere,
        },
      );
      return (res.data ?? []).map((e) => EtudiantDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<EtudiantDto> createEtudiant({required String nom, required String prenom, required int idFiliere}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/v1/etudiants',
        data: {'nom': nom, 'prenom': prenom, 'id_filiere': idFiliere},
      );
      return EtudiantDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<EtudiantDto> updateEtudiant({
    required int id,
    String? nom,
    String? prenom,
    int? idFiliere,
  }) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/etudiants/$id',
        data: {
          if (nom != null) 'nom': nom,
          if (prenom != null) 'prenom': prenom,
          if (idFiliere != null) 'id_filiere': idFiliere,
        },
      );
      return EtudiantDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<void> deleteEtudiant(int id) async {
    try {
      await _dio.delete('/api/v1/etudiants/$id');
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  // --- Séances ---
  @override
  Future<List<SeanceDto>> seances({
    String? dateDebut,
    String? dateFin,
    int? idFiliere,
    int? idModule,
    int? idProf,
  }) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/api/v1/seances',
        queryParameters: {
          if (dateDebut != null) 'date_debut': dateDebut,
          if (dateFin != null) 'date_fin': dateFin,
          if (idFiliere != null) 'id_filiere': idFiliere,
          if (idModule != null) 'id_module': idModule,
          if (idProf != null) 'id_prof': idProf,
        },
      );
      return (res.data ?? []).map((e) => SeanceDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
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
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/v1/seances',
        data: {
          'date_seance': dateSeance,
          'heure_debut': heureDebut,
          'heure_fin': heureFin,
          'id_prof': idProf,
          'id_module': idModule,
          'id_filiere': idFiliere,
        },
      );
      return SeanceDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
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
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/seances/$id',
        data: {
          if (dateSeance != null) 'date_seance': dateSeance,
          if (heureDebut != null) 'heure_debut': heureDebut,
          if (heureFin != null) 'heure_fin': heureFin,
          if (idProf != null) 'id_prof': idProf,
          if (idModule != null) 'id_module': idModule,
          if (idFiliere != null) 'id_filiere': idFiliere,
        },
      );
      return SeanceDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<void> deleteSeance(int id) async {
    try {
      await _dio.delete('/api/v1/seances/$id');
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<SeanceDto> seance(int id) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/v1/seances/$id');
      return SeanceDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  // --- Présences ---
  @override
  Future<List<PresenceDto>> presencesBySeance(int idSeance) async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/presences/seance/$idSeance');
      return (res.data ?? []).map((e) => PresenceDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<PresenceDto>> presencesByEtudiant(int idEtudiant) async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/presences/etudiant/$idEtudiant');
      return (res.data ?? []).map((e) => PresenceDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<PresenceDto>> bulkPresences(int idSeance, List<Map<String, dynamic>> items) async {
    try {
      final res = await _dio.post<List<dynamic>>(
        '/api/v1/presences/seance/$idSeance/bulk',
        data: {'items': items},
      );
      return (res.data ?? []).map((e) => PresenceDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<PresenceDto> updatePresence(int id, {required String statut, String? commentaire}) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/presences/$id',
        data: {
          'statut': statut,
          if (commentaire != null) 'commentaire': commentaire,
        },
      );
      return PresenceDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  // --- Stats ---
  @override
  Future<EtudiantPresenceStatsDto> statsEtudiant(int id) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/v1/stats/etudiant/$id');
      return EtudiantPresenceStatsDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<FiliereStatsDto>> statsFilieres() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/stats/filieres');
      return (res.data ?? []).map((e) => FiliereStatsDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<ModuleStatsDto>> statsModules() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/stats/modules');
      return (res.data ?? []).map((e) => ModuleStatsDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<PeriodStatsDto> statsPeriode({required String debut, required String fin}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/api/v1/stats/periode',
        queryParameters: {'date_debut': debut, 'date_fin': fin},
      );
      return PeriodStatsDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<SeanceDto>> mesSeancesProf() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/prof/mes-seances');
      return (res.data ?? []).map((e) => SeanceDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<EtudiantQrDto>> profEtudiantsAvecQr() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/prof/etudiants-qr');
      return (res.data ?? []).map((e) => EtudiantQrDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<EtudiantPublicScanDto> etudiantInfosParQrToken(String token) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/api/v1/public/etudiant-par-qr',
        queryParameters: {'token': token.trim()},
      );
      return EtudiantPublicScanDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<PresenceLigneDto>> etudiantPresencesParQrToken(String token) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/api/v1/public/etudiant-presences-par-qr',
        queryParameters: {'token': token.trim()},
      );
      return (res.data ?? []).map((e) => PresenceLigneDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<PresenceDto>> mesPresencesEtudiant() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/etudiant/mes-presences');
      return (res.data ?? []).map((e) => PresenceDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<EtudiantStatsMiniDto> etudiantStatsMini() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/v1/etudiant/stats-mini');
      return EtudiantStatsMiniDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<EtudiantAccueilDto> etudiantAccueilInfos() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/v1/etudiant/accueil-infos');
      return EtudiantAccueilDto.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<ModuleStatsEtudiantDto>> etudiantStatsParModule() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/etudiant/stats-par-module');
      return (res.data ?? []).map((e) => ModuleStatsEtudiantDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<ModuleStatsProfDto>> profStatsParModule() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/v1/prof/stats-par-module');
      return (res.data ?? []).map((e) => ModuleStatsProfDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<List<EtudiantStatsProfDto>> profStatsEtudiants({int? idModule}) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/api/v1/prof/stats-etudiants',
        queryParameters: {if (idModule != null) 'id_module': idModule},
      );
      return (res.data ?? []).map((e) => EtudiantStatsProfDto.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException(_err(e), statusCode: e.response?.statusCode);
    }
  }
}
