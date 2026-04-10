-- Corrige les libellés de modules si la base a été remplie avec un mauvais encodage (mojibake UTF-8).
-- À exécuter une fois sur PostgreSQL après diagnostic (noms du type "systÃ¨me").
-- Les id_module correspondent au seed standard init.sql + seed_demo_informatique_riche.sql.

UPDATE module SET nom_module = 'Programmation Web' WHERE id_module = 1;
UPDATE module SET nom_module = 'Base de données' WHERE id_module = 2;
UPDATE module SET nom_module = 'Réseaux' WHERE id_module = 3;
UPDATE module SET nom_module = 'Béton armé' WHERE id_module = 4;
UPDATE module SET nom_module = 'Comptabilité' WHERE id_module = 5;
UPDATE module SET nom_module = 'Cybersécurité' WHERE id_module = 6;
UPDATE module SET nom_module = 'Cryptographie' WHERE id_module = 7;
UPDATE module SET nom_module = 'Intelligence artificielle' WHERE id_module = 8;
UPDATE module SET nom_module = 'Développement mobile' WHERE id_module = 9;
UPDATE module SET nom_module = 'Administration système et réseaux' WHERE id_module = 10;
