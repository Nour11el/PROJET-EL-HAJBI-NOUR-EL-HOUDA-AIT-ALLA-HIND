from pydantic import BaseModel, Field


class ModuleBase(BaseModel):
    nom_module: str = Field(min_length=1, max_length=100)


class ModuleCreate(ModuleBase):
    id_filiere: int


class ModuleUpdate(BaseModel):
    nom_module: str | None = Field(default=None, min_length=1, max_length=100)
    id_filiere: int | None = None


class ModuleOut(ModuleBase):
    id_module: int
    id_filiere: int
    nom_filiere: str | None = None

    model_config = {"from_attributes": True}
