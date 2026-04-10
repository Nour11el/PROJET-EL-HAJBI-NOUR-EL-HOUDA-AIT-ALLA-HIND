import 'package:flutter/foundation.dart' show kIsWeb;

/// `true` = préférer les données en **SQLite** sur mobile / desktop (pas de FastAPI).
/// `false` = appels HTTP vers l’API (voir [kApiBaseUrl]).
/// Sur **le web**, SQLite n’est pas utilisé : on appelle toujours l’API (voir [useSqliteMode]).
const bool kUseLocalSqliteDatabase = true;

/// Vrai seulement si on utilise réellement SQLite (jamais sur le web).
bool get useSqliteMode => kUseLocalSqliteDatabase && !kIsWeb;
