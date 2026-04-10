-- Données de test (à exécuter après init.sql)

INSERT INTO filiere (nom_filiere) VALUES
    ('Informatique'),
    ('Génie Civil'),
    ('Gestion');

INSERT INTO module (nom_module, id_filiere) VALUES
    ('Programmation Web', 1),
    ('Base de données', 1),
    ('Réseaux', 1),
    ('Béton armé', 2),
    ('Comptabilité', 3);

INSERT INTO professeur (nom, prenom, email) VALUES
    ('Dupont', 'Jean', 'jean.dupont@gmail.com'),
    ('Martin', 'Sophie', 'sophie.martin@gmail.com'),
    ('Bernard', 'Paul', 'paul.bernard@gmail.com');

INSERT INTO etudiant (nom, prenom, id_filiere) VALUES
    ('Leroy', 'Alice', 1),
    ('Petit', 'Bob', 1),
    ('Moreau', 'Clara', 1),
    ('Simon', 'David', 2),
    ('Laurent', 'Eva', 3);

-- Compte admin : admin@gmail.com / Admin123!
-- Professeur (lié à id_prof=1 Dupont) : jean.dupont@gmail.com / Prof123!
-- Étudiant (Alice Leroy, id_etudiant=1) : alice.leroy@gmail.com / Etud123!
INSERT INTO utilisateur (email, password_hash, nom_complet, role, id_prof, id_etudiant) VALUES
    ('admin@gmail.com', '$2b$12$dPdNFg2wgu55nI.hZ4YsE.A97ZF5dxpURLOz29wIUBCSkDvtzfkp.', 'Administrateur', 'admin', NULL, NULL),
    ('jean.dupont@gmail.com', '$2b$12$fRxnauHK5df/FQUc7QSozue95EOuFTdo7bRbhA3H7jW4ahkerVZJS', 'Jean Dupont', 'professeur', 1, NULL),
    ('alice.leroy@gmail.com', '$2b$12$RnYVTiaOSHUFfVcfskYOsOcWUTLIOd7AZk/MmTMVM1bXEoCMLQpXK', 'Alice Leroy', 'etudiant', NULL, 1);

INSERT INTO seance (date_seance, heure_debut, heure_fin, id_prof, id_module, id_filiere) VALUES
    (CURRENT_DATE - 7, '08:00', '10:00', 1, 1, 1),
    (CURRENT_DATE - 5, '10:15', '12:15', 1, 2, 1),
    (CURRENT_DATE - 3, '14:00', '16:00', 2, 3, 1),
    (CURRENT_DATE, '09:00', '11:00', 3, 4, 2);

INSERT INTO presence (id_seance, id_etudiant, statut, commentaire) VALUES
    (1, 1, 'Present', NULL),
    (1, 2, 'Retard', 'Transport'),
    (1, 3, 'Absent', NULL),
    (2, 1, 'Present', NULL),
    (2, 2, 'Present', NULL),
    (2, 3, 'Justifie', 'Certificat médical'),
    (3, 1, 'Present', NULL),
    (3, 2, 'Absent', NULL),
    (3, 3, 'Present', NULL),
    (4, 4, 'Present', NULL);
