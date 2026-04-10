from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from app.models.etudiant import Etudiant
from app.models.filiere import Filiere
from app.models.module import Module
from app.models.seance import Seance
from app.schemas.filiere import FiliereCreate, FiliereUpdate


def get(db: Session, id_filiere: int) -> Filiere | None:
    return db.get(Filiere, id_filiere)


def get_multi(db: Session, skip: int = 0, limit: int = 100, q: str | None = None) -> list[Filiere]:
    stmt = select(Filiere).order_by(Filiere.nom_filiere)
    if q:
        stmt = stmt.where(Filiere.nom_filiere.ilike(f"%{q}%"))
    return list(db.scalars(stmt.offset(skip).limit(limit)).all())


def create(db: Session, obj: FiliereCreate) -> Filiere:
    row = Filiere(**obj.model_dump())
    db.add(row)
    db.commit()
    db.refresh(row)
    return row


def update(db: Session, id_filiere: int, obj: FiliereUpdate) -> Filiere | None:
    row = get(db, id_filiere)
    if not row:
        return None
    data = obj.model_dump(exclude_unset=True)
    for k, v in data.items():
        setattr(row, k, v)
    db.commit()
    db.refresh(row)
    return row


def delete(db: Session, id_filiere: int) -> bool:
    row = get(db, id_filiere)
    if not row:
        return False
    # Présences → séances ; modules et étudiants référencent la filière.
    db.execute(delete(Seance).where(Seance.id_filiere == id_filiere))
    db.execute(delete(Module).where(Module.id_filiere == id_filiere))
    db.execute(delete(Etudiant).where(Etudiant.id_filiere == id_filiere))
    db.delete(row)
    db.commit()
    return True


def count(db: Session) -> int:
    return db.scalar(select(func.count()).select_from(Filiere)) or 0
