from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.api.deps import EtudiantUser
from app.api.v1.presences import _to_out
from app.crud import etudiant as crud_etudiant
from app.crud import presence as crud_presence
from app.crud import stats as crud_stats
from app.db.session import get_db
from app.models.presence import Presence, StatutPresence
from app.models.professeur import Professeur
from app.models.seance import Seance
from app.schemas.portal import (
    EtudiantAccueilOut,
    EtudiantStatsMiniOut,
    ModuleResumeOut,
    ModuleStatsEtudiantOut,
    ProfesseurResumeOut,
)
from app.schemas.presence import PresenceOut

router = APIRouter(prefix="/etudiant", tags=["etudiant"])


@router.get("/mes-presences", response_model=list[PresenceOut])
def mes_presences(
    user: EtudiantUser,
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(500, ge=1, le=1000),
) -> list[PresenceOut]:
    assert user.id_etudiant is not None
    rows = crud_presence.list_for_etudiant(db, user.id_etudiant)
    sliced = rows[skip : skip + limit]
    return [_to_out(r) for r in sliced]


@router.get("/stats-par-module", response_model=list[ModuleStatsEtudiantOut])
def stats_par_module(user: EtudiantUser, db: Session = Depends(get_db)) -> list[ModuleStatsEtudiantOut]:
    assert user.id_etudiant is not None
    return crud_stats.stats_etudiant_par_module(db, user.id_etudiant)


@router.get("/accueil-infos", response_model=EtudiantAccueilOut)
def accueil_infos(user: EtudiantUser, db: Session = Depends(get_db)) -> EtudiantAccueilOut:
    assert user.id_etudiant is not None
    etu = crud_etudiant.get(db, user.id_etudiant)
    if not etu:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Étudiant introuvable")
    fi = etu.filiere
    st = crud_stats.stats_etudiant(db, user.id_etudiant)
    counts = crud_presence.count_statuts_for_etudiant(db, user.id_etudiant)
    total = sum(counts.values())
    mods = crud_stats.stats_etudiant_par_module(db, user.id_etudiant)
    modules = [
        ModuleResumeOut(nom_module=m.nom_module, taux_presence_pct=m.taux_presence_pct) for m in mods[:10]
    ]
    profs = db.scalars(
        select(Professeur)
        .join(Seance, Seance.id_prof == Professeur.id_prof)
        .where(Seance.id_filiere == etu.id_filiere)
        .distinct()
        .order_by(Professeur.nom, Professeur.prenom)
    ).all()
    professeurs = [ProfesseurResumeOut(nom=p.nom, prenom=p.prenom) for p in profs]
    return EtudiantAccueilOut(
        nom=etu.nom,
        prenom=etu.prenom,
        nom_filiere=fi.nom_filiere if fi else None,
        taux_presence_pct=st.taux_presence_pct if st else 0.0,
        nb_presences_enregistrees=total,
        modules=modules,
        professeurs=professeurs,
    )


@router.get("/stats-mini", response_model=EtudiantStatsMiniOut)
def stats_mini(user: EtudiantUser, db: Session = Depends(get_db)) -> EtudiantStatsMiniOut:
    assert user.id_etudiant is not None
    counts = crud_presence.count_statuts_for_etudiant(db, user.id_etudiant)
    total = db.scalar(select(func.count()).select_from(Presence).where(Presence.id_etudiant == user.id_etudiant)) or 0
    return EtudiantStatsMiniOut(
        total_seances=total,
        presents=counts.get("Present", 0),
        absents=counts.get("Absent", 0),
        retards=counts.get("Retard", 0),
        justifies=counts.get("Justifie", 0),
    )
