from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import CurrentUser
from app.crud import module as crud
from app.db.session import get_db
from app.models.module import Module
from app.schemas.module import ModuleCreate, ModuleOut, ModuleUpdate

router = APIRouter(prefix="/modules", tags=["modules"])


def _module_out(row: Module) -> ModuleOut:
    fi = row.filiere
    return ModuleOut(
        id_module=row.id_module,
        nom_module=row.nom_module,
        id_filiere=row.id_filiere,
        nom_filiere=fi.nom_filiere if fi else None,
    )


@router.get("", response_model=list[ModuleOut])
def list_modules(
    _: CurrentUser,
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    q: str | None = Query(None),
    id_filiere: int | None = Query(None, description="Limiter aux modules rattachés à cette filière"),
) -> list[ModuleOut]:
    rows = crud.get_multi(db, skip=skip, limit=limit, q=q, id_filiere=id_filiere)
    return [_module_out(r) for r in rows]


@router.get("/{id_module}", response_model=ModuleOut)
def get_module(_: CurrentUser, id_module: int, db: Session = Depends(get_db)) -> ModuleOut:
    row = crud.get(db, id_module)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Module introuvable")
    return _module_out(row)


@router.post("", response_model=ModuleOut, status_code=status.HTTP_201_CREATED)
def create_module(_: CurrentUser, body: ModuleCreate, db: Session = Depends(get_db)) -> ModuleOut:
    row = crud.create(db, body)
    row = crud.get(db, row.id_module)
    assert row is not None
    return _module_out(row)


@router.patch("/{id_module}", response_model=ModuleOut)
def update_module(_: CurrentUser, id_module: int, body: ModuleUpdate, db: Session = Depends(get_db)) -> ModuleOut:
    row = crud.update(db, id_module, body)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Module introuvable")
    row = crud.get(db, id_module)
    assert row is not None
    return _module_out(row)


@router.delete("/{id_module}", status_code=status.HTTP_204_NO_CONTENT)
def delete_module(_: CurrentUser, id_module: int, db: Session = Depends(get_db)) -> None:
    if not crud.delete(db, id_module):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Module introuvable")
