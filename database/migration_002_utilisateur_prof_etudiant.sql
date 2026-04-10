-- À exécuter si la base a été créée avec l’ancien init.sql (sans id_prof / id_etudiant).
-- Depuis la racine du projet :
--   psql -U postgres -d presence_etudiant -f database/migration_002_utilisateur_prof_etudiant.sql

ALTER TABLE utilisateur ADD COLUMN IF NOT EXISTS id_prof INTEGER REFERENCES professeur(id_prof) ON DELETE SET NULL;
ALTER TABLE utilisateur ADD COLUMN IF NOT EXISTS id_etudiant INTEGER REFERENCES etudiant(id_etudiant) ON DELETE SET NULL;

-- Comptes portail (mots de passe : Prof123! / Etud123!) — idempotent
INSERT INTO utilisateur (email, password_hash, nom_complet, role, id_prof, id_etudiant)
VALUES
  ('jean.dupont@gmail.com', '$2b$12$fRxnauHK5df/FQUc7QSozue95EOuFTdo7bRbhA3H7jW4ahkerVZJS', 'Jean Dupont', 'professeur', 1, NULL),
  ('alice.leroy@gmail.com', '$2b$12$RnYVTiaOSHUFfVcfskYOsOcWUTLIOd7AZk/MmTMVM1bXEoCMLQpXK', 'Alice Leroy', 'etudiant', NULL, 1)
ON CONFLICT (email) DO UPDATE SET
  password_hash = EXCLUDED.password_hash,
  nom_complet = EXCLUDED.nom_complet,
  role = EXCLUDED.role,
  id_prof = EXCLUDED.id_prof,
  id_etudiant = EXCLUDED.id_etudiant;
