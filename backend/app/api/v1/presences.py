from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.api.deps import CurrentUser
from app.models.utilisateur import Utilisateur
from app.crud import presence as crud
from app.crud import seance as crud_s
from app.db.session import get_db
from app.schemas.presence import PresenceBulkIn, PresenceCreate, PresenceOut, PresenceUpdate

router = APIRouter(prefix="/presences", tags=["presences"])


def _to_out(p) -> PresenceOut:
    et = p.etudiant
    se = p.seance
    mod = se.module if se else None
    return PresenceOut(
        id_presence=p.id_presence,
        id_seance=p.id_seance,
        id_etudiant=p.id_etudiant,
        statut=p.statut,
        commentaire=p.commentaire,
        etudiant_nom=et.nom if et else None,
        etudiant_prenom=et.prenom if et else None,
        date_seance=se.date_seance.isoformat() if se else None,
        nom_module=mod.nom_module if mod else None,
    )


@router.get("/seance/{id_seance}", response_model=list[PresenceOut])
def list_by_seance(_: CurrentUser, id_seance: int, db: Session = Depends(get_db)) -> list[PresenceOut]:
    if not crud_s.get(db, id_seance):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Séance introuvable")
    rows = crud.list_for_seance(db, id_seance)
    return [_to_out(r) for r in rows]


@router.get("/etudiant/{id_etudiant}", response_model=list[PresenceOut])
def list_by_etudiant(_: CurrentUser, id_etudiant: int, db: Session = Depends(get_db)) -> list[PresenceOut]:
    from app.crud import etudiant as crud_e

    if not crud_e.get(db, id_etudiant):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Étudiant introuvable")
    rows = crud.list_for_etudiant(db, id_etudiant)
    return [_to_out(r) for r in rows]


@router.get("/{id_presence}", response_model=PresenceOut)
def get_presence(_: CurrentUser, id_presence: int, db: Session = Depends(get_db)) -> PresenceOut:
    row = crud.get(db, id_presence)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Présence introuvable")
    row = crud.list_for_seance(db, row.id_seance)
    for r in row:
        if r.id_presence == id_presence:
            return _to_out(r)
    raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Présence introuvable")


@router.post("", response_model=PresenceOut, status_code=status.HTTP_201_CREATED)
def create_presence(_: CurrentUser, body: PresenceCreate, db: Session = Depends(get_db)) -> PresenceOut:
    if not crud_s.get(db, body.id_seance):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Séance invalide")
    try:
        row = crud.create(db, body)
    except ValueError as e:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e)) from e
    except Exception:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Impossible de créer la présence")
    rows = crud.list_for_seance(db, row.id_seance)
    for r in rows:
        if r.id_presence == row.id_presence:
            return _to_out(r)
    return _to_out(row)


@router.patch("/{id_presence}", response_model=PresenceOut)
def update_presence(_: CurrentUser, id_presence: int, body: PresenceUpdate, db: Session = Depends(get_db)) -> PresenceOut:
    row = crud.update(db, id_presence, body)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Présence introuvable")
    rows = crud.list_for_seance(db, row.id_seance)
    for r in rows:
        if r.id_presence == id_presence:
            return _to_out(r)
    return _to_out(row)


@router.delete("/{id_presence}", status_code=status.HTTP_204_NO_CONTENT)
def delete_presence(_: CurrentUser, id_presence: int, db: Session = Depends(get_db)) -> None:
    if not crud.delete(db, id_presence):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Présence introuvable")


def _ensure_can_edit_seance_bulk(user: Utilisateur, id_seance: int, db: Session) -> None:
    seance = crud_s.get(db, id_seance)
    if not seance:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Séance introuvable")
    if user.role == "etudiant":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Les étudiants ne peuvent pas modifier les feuilles de présence",
        )
    if user.role == "professeur" and user.id_prof is not None:
        if seance.id_prof != user.id_prof:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Cette séance n’est pas la vôtre",
            )


@router.post("/seance/{id_seance}/bulk", response_model=list[PresenceOut])
def bulk_upsert(user: CurrentUser, id_seance: int, body: PresenceBulkIn, db: Session = Depends(get_db)) -> list[PresenceOut]:
    _ensure_can_edit_seance_bulk(user, id_seance, db)
    try:
        crud.upsert_bulk_for_seance(db, id_seance, body)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e)) from e
    full = crud.list_for_seance(db, id_seance)
    return [_to_out(r) for r in full]
