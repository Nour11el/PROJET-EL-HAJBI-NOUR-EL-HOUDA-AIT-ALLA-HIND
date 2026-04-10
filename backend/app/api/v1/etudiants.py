from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import CurrentUser
from app.crud import etudiant as crud
from app.crud import filiere as crud_f
from app.db.session import get_db
from app.schemas.etudiant import EtudiantCreate, EtudiantOut, EtudiantUpdate

router = APIRouter(prefix="/etudiants", tags=["etudiants"])


def _to_out(row) -> EtudiantOut:
    nf = row.filiere.nom_filiere if row.filiere else None
    return EtudiantOut(
        id_etudiant=row.id_etudiant,
        nom=row.nom,
        prenom=row.prenom,
        id_filiere=row.id_filiere,
        nom_filiere=nf,
    )


@router.get("", response_model=list[EtudiantOut])
def list_etudiants(
    _: CurrentUser,
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    q: str | None = Query(None),
    id_filiere: int | None = Query(None),
) -> list[EtudiantOut]:
    rows = crud.get_multi(db, skip=skip, limit=limit, q=q, id_filiere=id_filiere)
    return [_to_out(r) for r in rows]


@router.get("/{id_etudiant}", response_model=EtudiantOut)
def get_etudiant(_: CurrentUser, id_etudiant: int, db: Session = Depends(get_db)) -> EtudiantOut:
    row = crud.get(db, id_etudiant)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Étudiant introuvable")
    db.refresh(row, ["filiere"])
    return _to_out(row)


@router.post("", response_model=EtudiantOut, status_code=status.HTTP_201_CREATED)
def create_etudiant(_: CurrentUser, body: EtudiantCreate, db: Session = Depends(get_db)) -> EtudiantOut:
    if not crud_f.get(db, body.id_filiere):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Filière invalide")
    row = crud.create(db, body)
    db.refresh(row, ["filiere"])
    return _to_out(row)


@router.patch("/{id_etudiant}", response_model=EtudiantOut)
def update_etudiant(
    _: CurrentUser, id_etudiant: int, body: EtudiantUpdate, db: Session = Depends(get_db)
) -> EtudiantOut:
    if body.id_filiere is not None and not crud_f.get(db, body.id_filiere):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Filière invalide")
    row = crud.update(db, id_etudiant, body)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Étudiant introuvable")
    db.refresh(row, ["filiere"])
    return _to_out(row)


@router.delete("/{id_etudiant}", status_code=status.HTTP_204_NO_CONTENT)
def delete_etudiant(_: CurrentUser, id_etudiant: int, db: Session = Depends(get_db)) -> None:
    if not crud.delete(db, id_etudiant):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Étudiant introuvable")
