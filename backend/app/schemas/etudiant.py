from pydantic import BaseModel, Field


class EtudiantBase(BaseModel):
    nom: str = Field(min_length=1, max_length=50)
    prenom: str = Field(min_length=1, max_length=50)
    id_filiere: int


class EtudiantCreate(EtudiantBase):
    pass


class EtudiantUpdate(BaseModel):
    nom: str | None = Field(default=None, min_length=1, max_length=50)
    prenom: str | None = Field(default=None, min_length=1, max_length=50)
    id_filiere: int | None = None


class EtudiantOut(EtudiantBase):
    id_etudiant: int
    nom_filiere: str | None = None

    model_config = {"from_attributes": True}
