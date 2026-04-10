from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import ProfesseurUser
from app.core.config import get_settings
from app.core.qr_token import create_etudiant_qr_token
from app.crud import etudiant as crud_etudiant
from app.crud import presence as crud_presence
from app.crud import seance as crud_seance
from app.crud import stats as crud_stats
from app.db.session import get_db
from app.schemas.portal import EtudiantStatsProfOut, ModuleStatsProfOut
from app.schemas.public_api import EtudiantQrOut
from app.schemas.seance import SeanceOut

router = APIRouter(prefix="/prof", tags=["professeur"])


def _to_seance_out(row) -> SeanceOut:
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


@router.get("/stats-par-module", response_model=list[ModuleStatsProfOut])
def stats_par_module(user: ProfesseurUser, db: Session = Depends(get_db)) -> list[ModuleStatsProfOut]:
    assert user.id_prof is not None
    return crud_stats.stats_prof_par_module(db, user.id_prof)


@router.get("/stats-etudiants", response_model=list[EtudiantStatsProfOut])
def stats_etudiants(
    user: ProfesseurUser,
    db: Session = Depends(get_db),
    id_module: int | None = Query(None, description="Filtrer sur un module enseigné"),
) -> list[EtudiantStatsProfOut]:
    assert user.id_prof is not None
    return crud_stats.stats_prof_etudiants(db, user.id_prof, id_module=id_module)


@router.get("/etudiants-qr", response_model=list[EtudiantQrOut])
def liste_etudiants_avec_qr(user: ProfesseurUser, db: Session = Depends(get_db)) -> list[EtudiantQrOut]:
    """Liste tous les étudiants avec un jeton QR profil (affichage / impression)."""
    assert user.id_prof is not None
    secret = get_settings().secret_key
    rows = crud_etudiant.get_multi(db, skip=0, limit=5000)
    out: list[EtudiantQrOut] = []
    for e in rows:
        fi = e.filiere
        token, exp = create_etudiant_qr_token(e.id_etudiant, secret, ttl_seconds=365 * 24 * 3600)
        st = crud_stats.stats_etudiant(db, e.id_etudiant)
        counts = crud_presence.count_statuts_for_etudiant(db, e.id_etudiant)
        total = sum(counts.values())
        out.append(
            EtudiantQrOut(
                id_etudiant=e.id_etudiant,
                nom=e.nom,
                prenom=e.prenom,
                nom_filiere=fi.nom_filiere if fi else None,
                token=token,
                expires_at=exp,
                nb_presences_enregistrees=total,
                nb_present=counts.get("Present", 0),
                nb_absent=counts.get("Absent", 0),
                nb_retard=counts.get("Retard", 0),
                nb_justifie=counts.get("Justifie", 0),
                taux_presence_pct=st.taux_presence_pct if st else 0.0,
            )
        )
    return out


@router.get("/mes-seances", response_model=list[SeanceOut])
def mes_seances(
    user: ProfesseurUser,
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(200, ge=1, le=500),
) -> list[SeanceOut]:
    rows = crud_seance.get_multi(db, skip=skip, limit=limit, id_prof=user.id_prof)
    return [_to_seance_out(r) for r in rows]


