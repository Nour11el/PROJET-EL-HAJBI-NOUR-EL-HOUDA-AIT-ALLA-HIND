/// URL de base de l'API FastAPI.
/// Android émulateur : `http://10.0.2.2:8001` — Web/Desktop : `http://127.0.0.1:8001`
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8001',
);

const String kTokenKey = 'jwt_access_token';

/// Stockage de l’`id_utilisateur` en mode SQLite (login sans JWT serveur).
const String kLocalUserIdKey = 'local_sqlite_user_id';

/// Secret HMAC pour les QR en mode SQLite (doit correspondre à `SECRET_KEY` du backend en prod).
const String kQrSigningSecret = String.fromEnvironment(
  'QR_SECRET',
  defaultValue: 'dev-secret-key-change-in-production-min-32-chars!!',
);
