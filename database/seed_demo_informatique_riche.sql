-- Enrichissement démo : filière Informatique (modules, comptes, séances).
-- Exécuter APRÈS database/seed.sql sur PostgreSQL.
-- Mots de passe : Prof123! (hash prof Sophie), Etud123! (hash étudiants).

INSERT INTO module (nom_module, id_filiere) VALUES
  ('Cybersécurité', 1),
  ('Cryptographie', 1),
  ('Intelligence artificielle', 1),
  ('Développement mobile', 1),
  ('Administration système et réseaux', 1);

INSERT INTO etudiant (nom, prenom, id_filiere) VALUES
  ('Benali', 'Samir', 1),
  ('Fofana', 'Aïcha', 1);

INSERT INTO utilisateur (email, password_hash, nom_complet, role, id_prof, id_etudiant) VALUES
  ('sophie.martin@gmail.com', '$2b$12$fRxnauHK5df/FQUc7QSozue95EOuFTdo7bRbhA3H7jW4ahkerVZJS', 'Sophie Martin', 'professeur', 2, NULL),
  ('samir.benali@gmail.com', '$2b$12$RnYVTiaOSHUFfVcfskYOsOcWUTLIOd7AZk/MmTMVM1bXEoCMLQpXK', 'Samir Benali', 'etudiant', NULL, 6),
  ('aicha.fofana@gmail.com', '$2b$12$RnYVTiaOSHUFfVcfskYOsOcWUTLIOd7AZk/MmTMVM1bXEoCMLQpXK', 'Aïcha Fofana', 'etudiant', NULL, 7);

INSERT INTO seance (date_seance, heure_debut, heure_fin, id_prof, id_module, id_filiere) VALUES
  (CURRENT_DATE, '09:00', '11:00', 2, 6, 1),
  (CURRENT_DATE + 1, '14:00', '16:00', 1, 7, 1),
  (CURRENT_DATE - 1, '10:00', '12:00', 1, 8, 1);

INSERT INTO presence (id_seance, id_etudiant, statut, commentaire) VALUES
  (5, 1, 'Present', NULL),
  (5, 2, 'Retard', 'Transport'),
  (5, 3, 'Present', NULL),
  (5, 6, 'Absent', NULL),
  (5, 7, 'Justifie', 'Certificat médical'),
  (6, 1, 'Present', NULL),
  (6, 2, 'Present', NULL),
  (6, 3, 'Absent', 'Non justifié'),
  (6, 6, 'Present', NULL),
  (6, 7, 'Present', NULL),
  (7, 1, 'Present', NULL),
  (7, 2, 'Present', NULL),
  (7, 3, 'Retard', NULL),
  (7, 6, 'Absent', NULL),
  (7, 7, 'Present', NULL);
