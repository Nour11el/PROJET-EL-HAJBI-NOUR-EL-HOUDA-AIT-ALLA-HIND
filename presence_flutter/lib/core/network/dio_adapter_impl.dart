import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Évite que Windows envoie localhost vers un proxy (requêtes qui ne se terminent jamais).
void configureDioAdapter(Dio dio) {
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient();
      client.findProxy = (uri) => 'DIRECT';
      return client;
    },
  );
}
