import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app/presence_app.dart';
import 'core/config/app_config.dart' show useSqliteMode;
import 'core/storage/shared_prefs_provider.dart';
import 'data/app_data_source_provider.dart';
import 'data/local/sqlite_helper.dart';
import 'features/auth/presentation/auth_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  if (useSqliteMode) {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }
  final prefs = await SharedPreferences.getInstance();
  final overrides = <Override>[
    sharedPreferencesProvider.overrideWithValue(prefs),
  ];
  if (useSqliteMode) {
    final db = await openAppDatabase();
    overrides.add(databaseProvider.overrideWithValue(db));
  }
  runApp(
    ProviderScope(
      overrides: overrides,
      child: const _BootstrapApp(),
    ),
  );
}

/// Initialise l’état d’auth depuis le stockage avant le premier rendu du routeur.
class _BootstrapApp extends ConsumerStatefulWidget {
  const _BootstrapApp();

  @override
  ConsumerState<_BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends ConsumerState<_BootstrapApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authControllerProvider.notifier).refreshFromStorage();
    });
  }

  @override
  Widget build(BuildContext context) {
    return const PresenceApp();
  }
}
