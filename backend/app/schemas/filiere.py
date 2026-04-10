from pydantic import BaseModel, Field


class FiliereBase(BaseModel):
    nom_filiere: str = Field(min_length=1, max_length=100)


class FiliereCreate(FiliereBase):
    pass


class FiliereUpdate(BaseModel):
    nom_filiere: str | None = Field(default=None, min_length=1, max_length=100)


class FiliereOut(FiliereBase):
    id_filiere: int

    model_config = {"from_attributes": True}
