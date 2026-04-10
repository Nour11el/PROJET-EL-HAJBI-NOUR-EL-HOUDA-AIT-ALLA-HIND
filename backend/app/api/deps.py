from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.core.security import decode_token
from app.crud import utilisateur as crud_user
from app.db.session import get_db
from app.models.utilisateur import Utilisateur

security = HTTPBearer(auto_error=False)


def get_current_user(
    creds: Annotated[HTTPAuthorizationCredentials | None, Depends(security)],
    db: Annotated[Session, Depends(get_db)],
) -> Utilisateur:
    if creds is None or not creds.credentials:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Non authentifié")
    try:
        payload = decode_token(creds.credentials)
    except ValueError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Token invalide")
    sub = payload.get("sub")
    if not sub:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Token invalide")
    user = crud_user.get(db, int(sub))
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Utilisateur introuvable")
    return user


CurrentUser = Annotated[Utilisateur, Depends(get_current_user)]


def require_professeur(user: Utilisateur = Depends(get_current_user)) -> Utilisateur:
    if user.role != "professeur":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Espace réservé aux professeurs")
    if user.id_prof is None:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Compte professeur non lié (id_prof manquant)")
    return user


def require_etudiant(user: Utilisateur = Depends(get_current_user)) -> Utilisateur:
    if user.role != "etudiant":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Espace réservé aux étudiants")
    if user.id_etudiant is None:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Compte étudiant non lié (id_etudiant manquant)")
    return user


ProfesseurUser = Annotated[Utilisateur, Depends(require_professeur)]
EtudiantUser = Annotated[Utilisateur, Depends(require_etudiant)]
