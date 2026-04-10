from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import CurrentUser
from app.crud import professeur as crud
from app.db.session import get_db
from app.schemas.professeur import ProfesseurCreate, ProfesseurOut, ProfesseurUpdate

router = APIRouter(prefix="/professeurs", tags=["professeurs"])


@router.get("", response_model=list[ProfesseurOut])
def list_professeurs(
    _: CurrentUser,
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    q: str | None = Query(None),
) -> list[ProfesseurOut]:
    rows = crud.get_multi(db, skip=skip, limit=limit, q=q)
    return [ProfesseurOut.model_validate(r) for r in rows]


@router.get("/{id_prof}", response_model=ProfesseurOut)
def get_professeur(_: CurrentUser, id_prof: int, db: Session = Depends(get_db)) -> ProfesseurOut:
    row = crud.get(db, id_prof)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Professeur introuvable")
    return ProfesseurOut.model_validate(row)


@router.post("", response_model=ProfesseurOut, status_code=status.HTTP_201_CREATED)
def create_professeur(_: CurrentUser, body: ProfesseurCreate, db: Session = Depends(get_db)) -> ProfesseurOut:
    if crud.get_by_email(db, body.email):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Email déjà utilisé")
    row = crud.create(db, body)
    return ProfesseurOut.model_validate(row)


@router.patch("/{id_prof}", response_model=ProfesseurOut)
def update_professeur(
    _: CurrentUser, id_prof: int, body: ProfesseurUpdate, db: Session = Depends(get_db)
) -> ProfesseurOut:
    if body.email:
        other = crud.get_by_email(db, body.email)
        if other and other.id_prof != id_prof:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Email déjà utilisé")
    row = crud.update(db, id_prof, body)
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Professeur introuvable")
    return ProfesseurOut.model_validate(row)


@router.delete("/{id_prof}", status_code=status.HTTP_204_NO_CONTENT)
def delete_professeur(_: CurrentUser, id_prof: int, db: Session = Depends(get_db)) -> None:
    if not crud.delete(db, id_prof):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Professeur introuvable")
