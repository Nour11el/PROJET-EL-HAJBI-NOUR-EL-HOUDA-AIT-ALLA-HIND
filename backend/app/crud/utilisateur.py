from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.utilisateur import Utilisateur


def get_by_email(db: Session, email: str) -> Utilisateur | None:
    return db.scalar(select(Utilisateur).where(Utilisateur.email == email))


def get(db: Session, id_utilisateur: int) -> Utilisateur | None:
    return db.get(Utilisateur, id_utilisateur)
