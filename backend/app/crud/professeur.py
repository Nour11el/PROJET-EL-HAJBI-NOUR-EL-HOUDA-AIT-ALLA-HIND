from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.professeur import Professeur
from app.schemas.professeur import ProfesseurCreate, ProfesseurUpdate


def get(db: Session, id_prof: int) -> Professeur | None:
    return db.get(Professeur, id_prof)


def get_by_email(db: Session, email: str) -> Professeur | None:
    return db.scalar(select(Professeur).where(Professeur.email == email))


def get_multi(db: Session, skip: int = 0, limit: int = 100, q: str | None = None) -> list[Professeur]:
    stmt = select(Professeur).order_by(Professeur.nom, Professeur.prenom)
    if q:
        like = f"%{q}%"
        stmt = stmt.where(
            (Professeur.nom.ilike(like))
            | (Professeur.prenom.ilike(like))
            | (Professeur.email.ilike(like))
        )
    return list(db.scalars(stmt.offset(skip).limit(limit)).all())


def create(db: Session, obj: ProfesseurCreate) -> Professeur:
    row = Professeur(**obj.model_dump())
    db.add(row)
    db.commit()
    db.refresh(row)
    return row


def update(db: Session, id_prof: int, obj: ProfesseurUpdate) -> Professeur | None:
    row = get(db, id_prof)
    if not row:
        return None
    data = obj.model_dump(exclude_unset=True)
    for k, v in data.items():
        setattr(row, k, v)
    db.commit()
    db.refresh(row)
    return row


def delete(db: Session, id_prof: int) -> bool:
    row = get(db, id_prof)
    if not row:
        return False
    db.delete(row)
    db.commit()
    return True


def count(db: Session) -> int:
    return db.scalar(select(func.count()).select_from(Professeur)) or 0
