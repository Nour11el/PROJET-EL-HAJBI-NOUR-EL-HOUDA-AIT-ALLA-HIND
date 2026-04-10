from pydantic import BaseModel, EmailStr, Field


class LoginRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1)


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"


class UserOut(BaseModel):
    id_utilisateur: int
    email: str
    nom_complet: str | None
    role: str
    id_prof: int | None = None
    id_etudiant: int | None = None

    model_config = {"from_attributes": True}
