from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from app.models.module import Module
from app.schemas.module import ModuleCreate, ModuleUpdate


def get(db: Session, id_module: int) -> Module | None:
    return db.scalar(select(Module).options(joinedload(Module.filiere)).where(Module.id_module == id_module))


def get_multi(
    db: Session,
    skip: int = 0,
    limit: int = 100,
    q: str | None = None,
    id_filiere: int | None = None,
) -> list[Module]:
    stmt = select(Module).options(joinedload(Module.filiere)).order_by(Module.nom_module)
    if q:
        stmt = stmt.where(Module.nom_module.ilike(f"%{q}%"))
    if id_filiere is not None:
        stmt = stmt.where(Module.id_filiere == id_filiere)
    return list(db.scalars(stmt.offset(skip).limit(limit)).all())


def create(db: Session, obj: ModuleCreate) -> Module:
    row = Module(**obj.model_dump())
    db.add(row)
    db.commit()
    db.refresh(row)
    return row


def update(db: Session, id_module: int, obj: ModuleUpdate) -> Module | None:
    row = get(db, id_module)
    if not row:
        return None
    data = obj.model_dump(exclude_unset=True)
    for k, v in data.items():
        setattr(row, k, v)
    db.commit()
    db.refresh(row)
    return row


def delete(db: Session, id_module: int) -> bool:
    row = get(db, id_module)
    if not row:
        return False
    db.delete(row)
    db.commit()
    return True


def count(db: Session) -> int:
    return db.scalar(select(func.count()).select_from(Module)) or 0
