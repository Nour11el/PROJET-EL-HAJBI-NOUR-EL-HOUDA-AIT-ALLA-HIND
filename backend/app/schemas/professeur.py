from pydantic import BaseModel, EmailStr, Field


class ProfesseurBase(BaseModel):
    nom: str = Field(min_length=1, max_length=50)
    prenom: str = Field(min_length=1, max_length=50)
    email: EmailStr


class ProfesseurCreate(ProfesseurBase):
    pass


class ProfesseurUpdate(BaseModel):
    nom: str | None = Field(default=None, min_length=1, max_length=50)
    prenom: str | None = Field(default=None, min_length=1, max_length=50)
    email: EmailStr | None = None


class ProfesseurOut(ProfesseurBase):
    id_prof: int

    model_config = {"from_attributes": True}
