import logging

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session

from app.api.deps import CurrentUser
from app.core.security import create_access_token, verify_password
from app.crud import utilisateur as crud_user
from app.db.session import get_db
from app.schemas.auth import LoginRequest, Token, UserOut

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/login", response_model=Token)
def login(body: LoginRequest, db: Session = Depends(get_db)) -> Token:
    try:
        user = crud_user.get_by_email(db, body.email)
    except (OperationalError, OSError, UnicodeDecodeError) as e:
        logger.exception("Erreur de connexion à la base de données")
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Impossible de joindre la base PostgreSQL. Vérifiez que PostgreSQL est démarré et que DATABASE_URL dans .env est correct.",
        ) from e
    if not user or not verify_password(body.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Email ou mot de passe incorrect")
    extra: dict = {"email": user.email, "role": user.role}
    if user.id_prof is not None:
        extra["id_prof"] = user.id_prof
    if user.id_etudiant is not None:
        extra["id_etudiant"] = user.id_etudiant
    token = create_access_token(user.id_utilisateur, extra=extra)
    return Token(access_token=token)


@router.get("/me", response_model=UserOut)
def me(user: CurrentUser) -> UserOut:
    return UserOut.model_validate(user)
