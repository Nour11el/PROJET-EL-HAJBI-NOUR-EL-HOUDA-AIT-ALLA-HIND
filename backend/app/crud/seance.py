from datetime import date

from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from app.models.seance import Seance
from app.schemas.seance import SeanceCreate, SeanceUpdate


def get(db: Session, id_seance: int) -> Seance | None:
    return db.get(Seance, id_seance)


def get_multi(
    db: Session,
    skip: int = 0,
    limit: int = 200,
    date_debut: date | None = None,
    date_fin: date | None = None,
    id_filiere: int | None = None,
    id_module: int | None = None,
    id_prof: int | None = None,
) -> list[Seance]:
    stmt = (
        select(Seance)
        .options(
            joinedload(Seance.professeur),
            joinedload(Seance.module),
            joinedload(Seance.filiere),
        )
        .order_by(Seance.date_seance.desc(), Seance.heure_debut.desc())
    )
    if date_debut is not None:
        stmt = stmt.where(Seance.date_seance >= date_debut)
    if date_fin is not None:
        stmt = stmt.where(Seance.date_seance <= date_fin)
    if id_filiere is not None:
        stmt = stmt.where(Seance.id_filiere == id_filiere)
    if id_module is not None:
        stmt = stmt.where(Seance.id_module == id_module)
    if id_prof is not None:
        stmt = stmt.where(Seance.id_prof == id_prof)
    return list(db.scalars(stmt.offset(skip).limit(limit)).unique().all())


def create(db: Session, obj: SeanceCreate) -> Seance:
    row = Seance(**obj.model_dump())
    db.add(row)
    db.commit()
    db.refresh(row)
    return row


def update(db: Session, id_seance: int, obj: SeanceUpdate) -> Seance | None:
    row = get(db, id_seance)
    if not row:
        return None
    data = obj.model_dump(exclude_unset=True)
    for k, v in data.items():
        setattr(row, k, v)
    db.commit()
    db.refresh(row)
    return row


def delete(db: Session, id_seance: int) -> bool:
    row = get(db, id_seance)
    if not row:
        return False
    db.delete(row)
    db.commit()
    return True


def count(db: Session) -> int:
    return db.scalar(select(func.count()).select_from(Seance)) or 0
