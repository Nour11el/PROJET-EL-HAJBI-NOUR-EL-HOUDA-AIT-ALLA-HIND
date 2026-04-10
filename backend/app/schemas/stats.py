from pydantic import BaseModel


class DashboardStats(BaseModel):
    nb_professeurs: int
    nb_modules: int
    nb_filieres: int
    nb_etudiants: int
    nb_seances: int
    nb_presences: int


class EtudiantPresenceStats(BaseModel):
    id_etudiant: int
    total_seances_filiere: int
    total_presences: int
    nb_present: int
    nb_absent: int
    nb_retard: int
    nb_justifie: int
    taux_presence_pct: float


class FiliereStats(BaseModel):
    id_filiere: int
    nom_filiere: str
    nb_etudiants: int
    nb_seances: int
    nb_presences: int
    taux_presence_pct: float


class ModuleStats(BaseModel):
    id_module: int
    nom_module: str
    nb_seances: int
    nb_presences: int
    taux_presence_pct: float


class PeriodStats(BaseModel):
    date_debut: str
    date_fin: str
    nb_seances: int
    nb_presences: int
    taux_presence_pct: float
