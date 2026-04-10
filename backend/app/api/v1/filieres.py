from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import CurrentUser
from app.crud import filiere as crud
from app.db.session import get_db
from app.schemas.filiere import FiliereCreate, FiliereOut, FiliereUpdate

router = APIRouter(prefix="/filieres", tags=["filieres"])


@router.get("", response_model=list[FiliereOut])
def list_filieres(
    _: CurrentUser,
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    q: str | None = Query(None),
) -> list[FiliereOut]:
    rows = crud.get_multi(db, skip=skip, limit=limit, q=q)
    return [FiliereOut.model_validate(r) for r in rows]


@router.get("/{id_filiere}", response_model=FiliereOut)
def get_filiere(_: CurrentUser, id_filiere: int, db: Session = Depends(get_db)) -> FiliereOut:
    row = crud.get(db, id_filiere)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Filière introuvable")
    return FiliereOut.model_validate(row)


@router.post("", response_model=FiliereOut, status_code=status.HTTP_201_CREATED)
def create_filiere(_: CurrentUser, body: FiliereCreate, db: Session = Depends(get_db)) -> FiliereOut:
    row = crud.create(db, body)
    return FiliereOut.model_validate(row)


@router.patch("/{id_filiere}", response_model=FiliereOut)
def update_filiere(
    _: CurrentUser, id_filiere: int, body: FiliereUpdate, db: Session = Depends(get_db)
) -> FiliereOut:
    row = crud.update(db, id_filiere, body)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Filière introuvable")
    return FiliereOut.model_validate(row)


@router.delete("/{id_filiere}", status_code=status.HTTP_204_NO_CONTENT)
def delete_filiere(_: CurrentUser, id_filiere: int, db: Session = Depends(get_db)) -> None:
    if not crud.delete(db, id_filiere):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Filière introuvable")
