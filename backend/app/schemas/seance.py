from datetime import date, time

from pydantic import BaseModel, Field, model_validator


class SeanceBase(BaseModel):
    date_seance: date
    heure_debut: time
    heure_fin: time
    id_prof: int
    id_module: int
    id_filiere: int

    @model_validator(mode="after")
    def check_heures(self) -> "SeanceBase":
        if self.heure_fin <= self.heure_debut:
            raise ValueError("heure_fin doit être strictement après heure_debut")
        return self


class SeanceCreate(SeanceBase):
    pass


class SeanceUpdate(BaseModel):
    date_seance: date | None = None
    heure_debut: time | None = None
    heure_fin: time | None = None
    id_prof: int | None = None
    id_module: int | None = None
    id_filiere: int | None = None

    @model_validator(mode="after")
    def check_heures(self) -> "SeanceUpdate":
        if self.heure_debut is not None and self.heure_fin is not None:
            if self.heure_fin <= self.heure_debut:
                raise ValueError("heure_fin doit être strictement après heure_debut")
        return self


class SeanceOut(SeanceBase):
    id_seance: int
    prof_nom: str | None = None
    prof_prenom: str | None = None
    nom_module: str | None = None
    nom_filiere: str | None = None

    model_config = {"from_attributes": True}
