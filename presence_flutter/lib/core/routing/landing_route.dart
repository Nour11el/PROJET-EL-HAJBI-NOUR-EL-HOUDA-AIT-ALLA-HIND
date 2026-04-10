/// Destination après connexion selon le rôle applicatif.
String landingPathForRole(String role) {
  switch (role) {
    case 'professeur':
      return '/prof/accueil';
    case 'etudiant':
      return '/etudiant/accueil';
    default:
      return '/dashboard';
  }
}

bool _isAdminShellPath(String loc) {
  return loc.startsWith('/dashboard') ||
      loc.startsWith('/filieres') ||
      loc.startsWith('/modules') ||
      loc.startsWith('/professeurs') ||
      loc.startsWith('/etudiants') ||
      loc.startsWith('/seances') ||
      loc.startsWith('/historique') ||
      loc.startsWith('/statistiques');
}

/// Espace professeur (`/prof/...`), sans confondre avec `/professeurs` (admin).
bool _isProfPortalPath(String loc) => loc == '/prof' || loc.startsWith('/prof/');

/// Espace étudiant (`/etudiant/...`), sans confondre avec `/etudiants` (admin).
bool _isEtudiantPortalPath(String loc) => loc == '/etudiant' || loc.startsWith('/etudiant/');

/// Redirections pour empêcher un prof / étudiant d’accéder au shell administrateur (et inversement).
String? authRedirectGuard({
  required bool loggedIn,
  required String matchedLocation,
  required String? role,
}) {
  if (!loggedIn) return null;
  final r = role ?? 'admin';
  final loc = matchedLocation;

  if (loc == '/login') {
    return landingPathForRole(r);
  }

  if (r == 'professeur') {
    if (_isAdminShellPath(loc) || _isEtudiantPortalPath(loc)) return '/prof/accueil';
    return null;
  }
  if (r == 'etudiant') {
    if (_isAdminShellPath(loc) || _isProfPortalPath(loc)) return '/etudiant/accueil';
    return null;
  }
  if (r == 'admin') {
    if (_isProfPortalPath(loc) || _isEtudiantPortalPath(loc)) return '/dashboard';
    return null;
  }
  return null;
}
