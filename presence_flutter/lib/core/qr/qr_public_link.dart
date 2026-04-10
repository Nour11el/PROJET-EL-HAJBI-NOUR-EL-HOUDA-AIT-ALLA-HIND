import 'package:flutter/foundation.dart' show kIsWeb;

/// URL publique à encoder dans le QR : ouverture dans le navigateur (téléphone, autre PC).
/// En web : origine courante. Sinon `--dart-define=PUBLIC_WEB_APP_URL=http://IP:port` (même URL que `flutter run -d chrome`).
String publicEtudiantQrUrl(String token) {
  final enc = Uri.encodeQueryComponent(token);
  if (kIsWeb) {
    final b = Uri.base;
    final port = b.hasPort ? ':${b.port}' : '';
    final origin = '${b.scheme}://${b.host}$port';
    return '$origin/#/public/etudiant-qr?token=$enc';
  }
  const fromEnv = String.fromEnvironment('PUBLIC_WEB_APP_URL', defaultValue: '');
  if (fromEnv.isNotEmpty) {
    final root = fromEnv.replaceAll(RegExp(r'/$'), '');
    return '$root/#/public/etudiant-qr?token=$enc';
  }
  return token;
}

/// Extrait le jeton si le scan renvoie une URL complète, sinon renvoie la chaîne brute.
String extractTokenFromScanPayload(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return t;
  final uri = Uri.tryParse(t);
  if (uri != null) {
    final q = uri.queryParameters['token'];
    if (q != null && q.isNotEmpty) return q;
    if (uri.fragment.contains('token=')) {
      final frag = uri.fragment;
      final part = frag.split('token=');
      if (part.length > 1) {
        return Uri.decodeComponent(part[1].split('&').first);
      }
    }
  }
  return t;
}
