from datetime import date

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import CurrentUser
from app.crud import filiere as crud_f
from app.crud import module as crud_m
from app.crud import professeur as crud_p
from app.crud import seance as crud
from app.db.session import get_db
from app.schemas.seance import SeanceCreate, SeanceOut, SeanceUpdate

router = APIRouter(prefix="/seances", tags=["seances"])


def _to_out(row) -> SeanceOut:
    pr = row.professeur
    mo = row.module
    fi = row.filiere
    return SeanceOut(
        id_seance=row.id_seance,
        date_seance=row.date_seance,
        heure_debut=row.heure_debut,
        heure_fin=row.heure_fin,
        id_prof=row.id_prof,
        id_module=row.id_module,
        id_filiere=row.id_filiere,
        prof_nom=pr.nom if pr else None,
        prof_prenom=pr.prenom if pr else None,
        nom_module=mo.nom_module if mo else None,
        nom_filiere=fi.nom_filiere if fi else None,
    )


@router.get("", response_model=list[SeanceOut])
def list_seances(
    _: CurrentUser,
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(200, ge=1, le=500),
    date_debut: date | None = Query(None),
    date_fin: date | None = Query(None),
    id_filiere: int | None = Query(None),
    id_module: int | None = Query(None),
    id_prof: int | None = Query(None),
) -> list[SeanceOut]:
    rows = crud.get_multi(
        db,
        skip=skip,
        limit=limit,
        date_debut=date_debut,
        date_fin=date_fin,
        id_filiere=id_filiere,
        id_module=id_module,
        id_prof=id_prof,
    )
    return [_to_out(r) for r in rows]


@router.get("/{id_seance}", response_model=SeanceOut)
def get_seance(_: CurrentUser, id_seance: int, db: Session = Depends(get_db)) -> SeanceOut:
    row = crud.get(db, id_seance)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Séance introuvable")
    return _to_out(row)


@router.post("", response_model=SeanceOut, status_code=status.HTTP_201_CREATED)
def create_seance(_: CurrentUser, body: SeanceCreate, db: Session = Depends(get_db)) -> SeanceOut:
    if not crud_p.get(db, body.id_prof):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Professeur invalide")
    if not crud_m.get(db, body.id_module):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Module invalide")
    if not crud_f.get(db, body.id_filiere):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Filière invalide")
    row = crud.create(db, body)
    row = crud.get(db, row.id_seance)
    assert row
    return _to_out(row)


@router.patch("/{id_seance}", response_model=SeanceOut)
def update_seance(_: CurrentUser, id_seance: int, body: SeanceUpdate, db: Session = Depends(get_db)) -> SeanceOut:
    if body.id_prof is not None and not crud_p.get(db, body.id_prof):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Professeur invalide")
    if body.id_module is not None and not crud_m.get(db, body.id_module):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Module invalide")
    if body.id_filiere is not None and not crud_f.get(db, body.id_filiere):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Filière invalide")
    row = crud.update(db, id_seance, body)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Séance introuvable")
    row = crud.get(db, id_seance)
    assert row
    return _to_out(row)


@router.delete("/{id_seance}", status_code=status.HTTP_204_NO_CONTENT)
def delete_seance(_: CurrentUser, id_seance: int, db: Session = Depends(get_db)) -> None:
    if not crud.delete(db, id_seance):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Séance introuvable")
