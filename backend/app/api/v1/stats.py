from datetime import date

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import CurrentUser
from app.crud import stats as crud_stats
from app.db.session import get_db
from app.schemas.stats import (
    DashboardStats,
    EtudiantPresenceStats,
    FiliereStats,
    ModuleStats,
    PeriodStats,
)

router = APIRouter(prefix="/stats", tags=["stats"])


@router.get("/dashboard", response_model=DashboardStats)
def dashboard(_: CurrentUser, db: Session = Depends(get_db)) -> DashboardStats:
    return crud_stats.dashboard(db)


@router.get("/etudiant/{id_etudiant}", response_model=EtudiantPresenceStats)
def stats_etudiant(_: CurrentUser, id_etudiant: int, db: Session = Depends(get_db)) -> EtudiantPresenceStats:
    out = crud_stats.stats_etudiant(db, id_etudiant)
    if not out:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Étudiant introuvable")
    return out


@router.get("/filieres", response_model=list[FiliereStats])
def stats_filieres(_: CurrentUser, db: Session = Depends(get_db)) -> list[FiliereStats]:
    return crud_stats.stats_by_filiere(db)


@router.get("/modules", response_model=list[ModuleStats])
def stats_modules(_: CurrentUser, db: Session = Depends(get_db)) -> list[ModuleStats]:
    return crud_stats.stats_by_module(db)


@router.get("/periode", response_model=PeriodStats)
def stats_periode(
    _: CurrentUser,
    db: Session = Depends(get_db),
    date_debut: date = Query(...),
    date_fin: date = Query(...),
) -> PeriodStats:
    if date_fin < date_debut:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="date_fin < date_debut")
    return crud_stats.stats_period(db, date_debut, date_fin)
