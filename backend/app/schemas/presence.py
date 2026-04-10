from pydantic import BaseModel, Field

from app.models.presence import StatutPresence


class PresenceBase(BaseModel):
    id_seance: int
    id_etudiant: int
    statut: StatutPresence
    commentaire: str | None = None


class PresenceCreate(PresenceBase):
    pass


class PresenceUpdate(BaseModel):
    statut: StatutPresence | None = None
    commentaire: str | None = None


class PresenceOut(BaseModel):
    id_presence: int
    id_seance: int
    id_etudiant: int
    statut: StatutPresence
    commentaire: str | None
    etudiant_nom: str | None = None
    etudiant_prenom: str | None = None
    date_seance: str | None = None
    nom_module: str | None = None

    model_config = {"from_attributes": True}


class PresenceBulkItem(BaseModel):
    id_etudiant: int
    statut: StatutPresence
    commentaire: str | None = None


class PresenceBulkIn(BaseModel):
    items: list[PresenceBulkItem] = Field(default_factory=list)
