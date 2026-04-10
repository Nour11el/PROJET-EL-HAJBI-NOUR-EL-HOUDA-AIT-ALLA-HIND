-- Schéma PostgreSQL - Gestion des présences étudiants
-- Tables principales conformes au cahier des charges + table utilisateur pour JWT

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

DROP TABLE IF EXISTS presence CASCADE;
DROP TABLE IF EXISTS seance CASCADE;
DROP TABLE IF EXISTS etudiant CASCADE;
DROP TABLE IF EXISTS module CASCADE;
DROP TABLE IF EXISTS filiere CASCADE;
DROP TABLE IF EXISTS professeur CASCADE;
DROP TABLE IF EXISTS utilisateur CASCADE;
DROP TYPE IF EXISTS statut_presence CASCADE;

CREATE TYPE statut_presence AS ENUM ('Present', 'Absent', 'Retard', 'Justifie');

CREATE TABLE professeur (
    id_prof SERIAL PRIMARY KEY,
    nom VARCHAR(50) NOT NULL,
    prenom VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE filiere (
    id_filiere SERIAL PRIMARY KEY,
    nom_filiere VARCHAR(100) NOT NULL
);

CREATE TABLE module (
    id_module SERIAL PRIMARY KEY,
    nom_module VARCHAR(100) NOT NULL,
    id_filiere INTEGER NOT NULL REFERENCES filiere(id_filiere) ON DELETE RESTRICT
);

CREATE TABLE etudiant (
    id_etudiant SERIAL PRIMARY KEY,
    nom VARCHAR(50) NOT NULL,
    prenom VARCHAR(50) NOT NULL,
    id_filiere INTEGER NOT NULL REFERENCES filiere(id_filiere) ON DELETE RESTRICT
);

CREATE TABLE seance (
    id_seance SERIAL PRIMARY KEY,
    date_seance DATE NOT NULL,
    heure_debut TIME NOT NULL,
    heure_fin TIME NOT NULL,
    id_prof INTEGER NOT NULL REFERENCES professeur(id_prof) ON DELETE RESTRICT,
    id_module INTEGER NOT NULL REFERENCES module(id_module) ON DELETE RESTRICT,
    id_filiere INTEGER NOT NULL REFERENCES filiere(id_filiere) ON DELETE RESTRICT,
    CONSTRAINT chk_heures CHECK (heure_fin > heure_debut)
);

CREATE TABLE presence (
    id_presence SERIAL PRIMARY KEY,
    id_seance INTEGER NOT NULL REFERENCES seance(id_seance) ON DELETE CASCADE,
    id_etudiant INTEGER NOT NULL REFERENCES etudiant(id_etudiant) ON DELETE CASCADE,
    statut statut_presence NOT NULL DEFAULT 'Absent',
    commentaire TEXT,
    CONSTRAINT uq_presence_seance_etudiant UNIQUE (id_seance, id_etudiant)
);

-- Comptes applicatifs (JWT) — hors entités métier du schéma pédagogique
CREATE TABLE utilisateur (
    id_utilisateur SERIAL PRIMARY KEY,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    nom_complet VARCHAR(100),
    role VARCHAR(20) NOT NULL DEFAULT 'admin',
    id_prof INTEGER REFERENCES professeur(id_prof) ON DELETE SET NULL,
    id_etudiant INTEGER REFERENCES etudiant(id_etudiant) ON DELETE SET NULL
);

CREATE INDEX idx_etudiant_filiere ON etudiant(id_filiere);
CREATE INDEX idx_seance_date ON seance(date_seance);
CREATE INDEX idx_seance_filiere ON seance(id_filiere);
CREATE INDEX idx_presence_seance ON presence(id_seance);
CREATE INDEX idx_presence_etudiant ON presence(id_etudiant);
