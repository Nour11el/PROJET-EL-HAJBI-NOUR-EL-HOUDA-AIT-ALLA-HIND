from pydantic import BaseModel, Field


class QrTokenOut(BaseModel):
    token: str = Field(description="Contenu à encoder dans le QR (ou afficher tel quel)")
    expires_at: int = Field(description="Expiration Unix (secondes)")


class ScanQrIn(BaseModel):
    token: str = Field(min_length=8)


class EtudiantStatsMiniOut(BaseModel):
    total_seances: int
    presents: int
    absents: int
    retards: int
    justifies: int


class ModuleStatsEtudiantOut(BaseModel):
    """Statistiques de présence d’un étudiant pour un module (séances de sa filière)."""

    id_module: int
    nom_module: str
    nb_seances_module_filiere: int
    nb_presences_enregistrees: int
    nb_present: int
    nb_absent: int
    nb_retard: int
    nb_justifie: int
    taux_presence_pct: float


class ModuleStatsProfOut(BaseModel):
    """Agrégat des présences pour les séances du professeur dans un module."""

    id_module: int
    nom_module: str
    nb_seances: int
    nb_presences: int
    nb_present: int
    nb_absent: int
    nb_retard: int
    nb_justifie: int
    taux_presence_pct: float


class EtudiantStatsProfOut(BaseModel):
    """Présences agrégées par étudiant sur les séances du professeur (optionnellement un module)."""

    id_etudiant: int
    nom: str
    prenom: str
    nb_present: int
    nb_absent: int
    nb_retard: int
    nb_justifie: int
    nb_presences: int
    taux_presence_pct: float


class ModuleResumeOut(BaseModel):
    nom_module: str
    taux_presence_pct: float


class ProfesseurResumeOut(BaseModel):
    nom: str
    prenom: str


class EtudiantAccueilOut(BaseModel):
    """Bloc d’informations pour l’accueil étudiant (filière, modules, profs de la filière)."""

    nom: str
    prenom: str
    nom_filiere: str | None = None
    taux_presence_pct: float
    nb_presences_enregistrees: int
    modules: list[ModuleResumeOut]
    professeurs: list[ProfesseurResumeOut]
