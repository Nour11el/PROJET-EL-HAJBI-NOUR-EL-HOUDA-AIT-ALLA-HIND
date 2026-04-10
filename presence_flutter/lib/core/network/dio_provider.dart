import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_constants.dart';
import '../storage/shared_prefs_provider.dart';
import 'dio_adapter_impl.dart' if (dart.library.html) 'dio_adapter_impl_stub.dart' as dio_adapter;

final dioProvider = Provider<Dio>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: kApiBaseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    ),
  );
  dio_adapter.configureDioAdapter(dio);
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final t = prefs.getString(kTokenKey);
        if (t != null && t.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $t';
        }
        return handler.next(options);
      },
    ),
  );
  return dio;
});
