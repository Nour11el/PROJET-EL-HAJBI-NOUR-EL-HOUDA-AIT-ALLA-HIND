import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../core/config/app_config.dart' show useSqliteMode;
import '../core/network/dio_provider.dart';
import '../core/storage/shared_prefs_provider.dart';
import 'app_data_source.dart';
import 'local/sqlite_app_data_source.dart';
import 'remote_data_source.dart';

/// En mode API, reste `null`. En mode SQLite, doit être surchargé dans [main] avec [openAppDatabase].
final databaseProvider = Provider<Database?>((ref) => null);

final appDataSourceProvider = Provider<AppDataSource>((ref) {
  if (useSqliteMode) {
    final db = ref.watch(databaseProvider);
    if (db == null) {
      throw StateError(
        'Mode SQLite : surchargez databaseProvider dans main() après openAppDatabase().',
      );
    }
    return SqliteAppDataSource(db, ref.watch(sharedPreferencesProvider));
  }
  return RemoteDataSource(ref.watch(dioProvider));
});

/// Alias historique : pointe vers [appDataSourceProvider].
final remoteDataSourceProvider = appDataSourceProvider;
