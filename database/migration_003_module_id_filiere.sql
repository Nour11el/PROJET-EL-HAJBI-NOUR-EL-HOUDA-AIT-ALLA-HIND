-- Ajoute la filière à chaque module (filtrage admin) + rattache les données existantes.
-- À exécuter sur une base déjà créée avec l’ancien schéma sans id_filiere sur module.

ALTER TABLE module ADD COLUMN IF NOT EXISTS id_filiere INTEGER REFERENCES filiere(id_filiere);

UPDATE module m
SET id_filiere = s.id_filiere
FROM (
    SELECT DISTINCT ON (id_module) id_module, id_filiere
    FROM seance
    ORDER BY id_module, id_filiere
) s
WHERE m.id_module = s.id_module AND m.id_filiere IS NULL;

UPDATE module
SET id_filiere = (SELECT id_filiere FROM filiere ORDER BY id_filiere LIMIT 1)
WHERE id_filiere IS NULL;

ALTER TABLE module ALTER COLUMN id_filiere SET NOT NULL;
