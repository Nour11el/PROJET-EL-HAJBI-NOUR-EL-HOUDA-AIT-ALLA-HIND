import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Même algorithme que `backend/app/core/qr_token.py` (HMAC-SHA256 + base64url).
String createSeanceQrToken(int idSeance, String secret, {int ttlSeconds = 7200}) {
  final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + ttlSeconds;
  final payload = '$idSeance:$exp';
  final sig = Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(payload)).toString();
  final raw = '$payload:$sig';
  var b64 = base64Url.encode(utf8.encode(raw));
  while (b64.endsWith('=')) {
    b64 = b64.substring(0, b64.length - 1);
  }
  return b64;
}

/// Retourne `(idSeance, null)` ou `(null, messageErreur)`.
(int?, String?) verifySeanceQrToken(String token, String secret) {
  try {
    final t = token.trim();
    final pad = '=' * ((4 - t.length % 4) % 4);
    final raw = utf8.decode(base64Url.decode('$t$pad'));
    final idx1 = raw.indexOf(':');
    final idx2 = raw.indexOf(':', idx1 + 1);
    if (idx1 < 0 || idx2 < 0) {
      return (null, 'Format de jeton invalide');
    }
    final idSeance = int.tryParse(raw.substring(0, idx1));
    final exp = int.tryParse(raw.substring(idx1 + 1, idx2));
    final sig = raw.substring(idx2 + 1);
    if (idSeance == null || exp == null) {
      return (null, 'Format de jeton invalide');
    }
    final payload = '$idSeance:$exp';
    final expected = Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(payload)).toString();
    if (expected != sig) {
      return (null, 'Signature invalide');
    }
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (now > exp) {
      return (null, 'QR expiré — demandez un nouveau code au professeur');
    }
    return (idSeance, null);
  } catch (_) {
    return (null, 'Jeton illisible');
  }
}

/// QR profil étudiant (`e:id:expiration`) — aligné sur `create_etudiant_qr_token` Python.
String createEtudiantQrToken(int idEtudiant, String secret, {int ttlSeconds = 31536000}) {
  final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + ttlSeconds;
  final payload = 'e:$idEtudiant:$exp';
  final sig = Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(payload)).toString();
  final raw = '$payload:$sig';
  var b64 = base64Url.encode(utf8.encode(raw));
  while (b64.endsWith('=')) {
    b64 = b64.substring(0, b64.length - 1);
  }
  return b64;
}

/// Retourne `(idEtudiant, null)` ou `(null, messageErreur)`.
(int?, String?) verifyEtudiantQrToken(String token, String secret) {
  try {
    final t = token.trim();
    final pad = '=' * ((4 - t.length % 4) % 4);
    final raw = utf8.decode(base64Url.decode('$t$pad'));
    final idx = raw.lastIndexOf(':');
    if (idx <= 0) {
      return (null, 'Format de jeton invalide');
    }
    final body = raw.substring(0, idx);
    final sig = raw.substring(idx + 1);
    final parts = body.split(':');
    if (parts.length != 3 || parts[0] != 'e') {
      return (null, 'Ce n’est pas un QR étudiant');
    }
    final idEtudiant = int.tryParse(parts[1]);
    final exp = int.tryParse(parts[2]);
    if (idEtudiant == null || exp == null) {
      return (null, 'Format de jeton invalide');
    }
    final payload = 'e:$idEtudiant:$exp';
    final expected = Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(payload)).toString();
    if (expected != sig) {
      return (null, 'Signature invalide');
    }
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (now > exp) {
      return (null, 'QR expiré — régénérez depuis l’espace professeur');
    }
    return (idEtudiant, null);
  } catch (_) {
    return (null, 'Jeton illisible');
  }
}
