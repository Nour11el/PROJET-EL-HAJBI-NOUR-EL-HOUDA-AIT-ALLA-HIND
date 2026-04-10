import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/config/app_config.dart' show useSqliteMode;
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/storage/shared_prefs_provider.dart';
import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';

const String _kLocalFakeJwt = 'local_sqlite_session';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(dioProvider),
    ref.watch(sharedPreferencesProvider),
    localDb: useSqliteMode ? ref.watch(databaseProvider) : null,
  );
});

class AuthRepository {
  AuthRepository(this._dio, this._prefs, {Database? localDb}) : _localDb = localDb;

  final Dio _dio;
  final SharedPreferences _prefs;
  final Database? _localDb;

  Future<String> login(String email, String password) async {
    if (useSqliteMode) {
      final db = _localDb;
      if (db == null) {
        throw ApiException('Base locale non initialisée', statusCode: null);
      }
      final rows = await db.query('utilisateur', where: 'email = ?', whereArgs: [email.trim()]);
      if (rows.isEmpty) {
        throw ApiException('Identifiants invalides', statusCode: 401);
      }
      final expected = rows.first['password_hash'] as String;
      final hash = sha256.convert(utf8.encode(password)).toString();
      if (hash != expected) {
        throw ApiException('Identifiants invalides', statusCode: 401);
      }
      final id = rows.first['id_utilisateur'] as int;
      await _prefs.setString(kTokenKey, _kLocalFakeJwt);
      await _prefs.setInt(kLocalUserIdKey, id);
      return _kLocalFakeJwt;
    }
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: {'email': email, 'password': password},
      );
      final token = res.data!['access_token'] as String;
      await _prefs.setString(kTokenKey, token);
      return token;
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? (e.response!.data as Map)['detail'] : e.message;
      throw ApiException(msg?.toString() ?? 'Connexion impossible', statusCode: e.response?.statusCode);
    }
  }

  Future<void> logout() async {
    await _prefs.remove(kTokenKey);
    await _prefs.remove(kLocalUserIdKey);
  }

  String? get token => _prefs.getString(kTokenKey);

  Future<UserInfo> me() async {
    if (useSqliteMode) {
      final db = _localDb;
      if (db == null) {
        throw ApiException('Base locale non initialisée', statusCode: null);
      }
      final id = _prefs.getInt(kLocalUserIdKey);
      if (id == null) {
        throw ApiException('Non connecté', statusCode: 401);
      }
      final rows = await db.query('utilisateur', where: 'id_utilisateur = ?', whereArgs: [id]);
      if (rows.isEmpty) {
        throw ApiException('Utilisateur introuvable', statusCode: 404);
      }
      final r = rows.first;
      return UserInfo(
        idUtilisateur: r['id_utilisateur'] as int,
        email: r['email'] as String,
        nomComplet: r['nom_complet'] as String?,
        role: r['role'] as String,
        idProf: r['id_prof'] as int?,
        idEtudiant: r['id_etudiant'] as int?,
      );
    }
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/v1/auth/me');
      return UserInfo.fromJson(res.data!);
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? (e.response!.data as Map)['detail'] : e.message;
      throw ApiException(msg?.toString() ?? 'Erreur profil', statusCode: e.response?.statusCode);
    }
  }
}
