from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from app.models.etudiant import Etudiant
from app.models.filiere import Filiere
from app.schemas.etudiant import EtudiantCreate, EtudiantUpdate


def get(db: Session, id_etudiant: int) -> Etudiant | None:
    return db.scalar(
        select(Etudiant).options(joinedload(Etudiant.filiere)).where(Etudiant.id_etudiant == id_etudiant)
    )


def get_multi(
    db: Session,
    skip: int = 0,
    limit: int = 100,
    q: str | None = None,
    id_filiere: int | None = None,
) -> list[Etudiant]:
    stmt = select(Etudiant).options(joinedload(Etudiant.filiere)).order_by(Etudiant.nom, Etudiant.prenom)
    if q:
        like = f"%{q}%"
        stmt = stmt.where((Etudiant.nom.ilike(like)) | (Etudiant.prenom.ilike(like)))
    if id_filiere is not None:
        stmt = stmt.where(Etudiant.id_filiere == id_filiere)
    return list(db.scalars(stmt.offset(skip).limit(limit)).all())


def create(db: Session, obj: EtudiantCreate) -> Etudiant:
    row = Etudiant(**obj.model_dump())
    db.add(row)
    db.commit()
    db.refresh(row)
    return row


def update(db: Session, id_etudiant: int, obj: EtudiantUpdate) -> Etudiant | None:
    row = get(db, id_etudiant)
    if not row:
        return None
    data = obj.model_dump(exclude_unset=True)
    for k, v in data.items():
        setattr(row, k, v)
    db.commit()
    db.refresh(row)
    return row


def delete(db: Session, id_etudiant: int) -> bool:
    row = get(db, id_etudiant)
    if not row:
        return False
    db.delete(row)
    db.commit()
    return True


def count(db: Session) -> int:
    return db.scalar(select(func.count()).select_from(Etudiant)) or 0


def count_by_filiere(db: Session, id_filiere: int) -> int:
    return db.scalar(select(func.count()).select_from(Etudiant).where(Etudiant.id_filiere == id_filiere)) or 0
