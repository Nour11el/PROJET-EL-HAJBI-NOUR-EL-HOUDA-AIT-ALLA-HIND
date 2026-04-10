from pydantic import BaseModel, Field


class EtudiantQrOut(BaseModel):
    """Étudiant + jeton signé pour affichage QR (espace professeur)."""

    id_etudiant: int
    nom: str
    prenom: str
    nom_filiere: str | None = None
    token: str
    expires_at: int = Field(description="Expiration Unix du jeton")
    nb_presences_enregistrees: int = 0
    nb_present: int = 0
    nb_absent: int = 0
    nb_retard: int = 0
    nb_justifie: int = 0
    taux_presence_pct: float = 0.0


class PresenceLigneQrOut(BaseModel):
    """Une ligne de présence pour affichage public (QR)."""

    date_seance: str
    nom_module: str
    statut: str


class EtudiantPublicScanOut(BaseModel):
    """Infos affichées après scan d’un QR étudiant (lecture seule)."""

    id_etudiant: int
    nom: str
    prenom: str
    nom_filiere: str | None = None
    nb_presences_enregistrees: int
    nb_present: int
    nb_absent: int
    nb_retard: int
    nb_justifie: int
    taux_presence_pct: float
