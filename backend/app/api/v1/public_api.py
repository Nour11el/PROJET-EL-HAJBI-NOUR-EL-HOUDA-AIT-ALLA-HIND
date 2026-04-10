from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.qr_token import verify_etudiant_qr_token
from app.crud import etudiant as crud_etudiant
from app.crud import presence as crud_presence
from app.crud import stats as crud_stats
from app.db.session import get_db
from app.schemas.public_api import EtudiantPublicScanOut, PresenceLigneQrOut

router = APIRouter(prefix="/public", tags=["public"])


@router.get("/etudiant-par-qr", response_model=EtudiantPublicScanOut)
def etudiant_par_qr(token: str = Query(..., min_length=8), db: Session = Depends(get_db)) -> EtudiantPublicScanOut:
    """Décodage d’un QR profil étudiant (sans authentification — jeton signé)."""
    secret = get_settings().secret_key
    id_etu, err = verify_etudiant_qr_token(token.strip(), secret)
    if err or id_etu is None:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=err or "Jeton invalide")
    etu = crud_etudiant.get(db, id_etu)
    if not etu:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Étudiant introuvable")
    fi = etu.filiere
    st = crud_stats.stats_etudiant(db, id_etu)
    counts = crud_presence.count_statuts_for_etudiant(db, id_etu)
    total = sum(counts.values())
    return EtudiantPublicScanOut(
        id_etudiant=etu.id_etudiant,
        nom=etu.nom,
        prenom=etu.prenom,
        nom_filiere=fi.nom_filiere if fi else None,
        nb_presences_enregistrees=total,
        nb_present=counts.get("Present", 0),
        nb_absent=counts.get("Absent", 0),
        nb_retard=counts.get("Retard", 0),
        nb_justifie=counts.get("Justifie", 0),
        taux_presence_pct=st.taux_presence_pct if st else 0.0,
    )


@router.get("/etudiant-presences-par-qr", response_model=list[PresenceLigneQrOut])
def etudiant_presences_par_qr(token: str = Query(..., min_length=8), db: Session = Depends(get_db)) -> list[PresenceLigneQrOut]:
    """Historique date / module / statut pour un jeton QR valide (sans login)."""
    secret = get_settings().secret_key
    id_etu, err = verify_etudiant_qr_token(token.strip(), secret)
    if err or id_etu is None:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=err or "Jeton invalide")
    if not crud_etudiant.get(db, id_etu):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Étudiant introuvable")
    rows = crud_presence.list_for_etudiant(db, id_etu)
    out: list[PresenceLigneQrOut] = []
    for p in rows:
        se = p.seance
        mod = se.module if se else None
        out.append(
            PresenceLigneQrOut(
                date_seance=se.date_seance.isoformat() if se else "",
                nom_module=mod.nom_module if mod else "",
                statut=p.statut.value,
            )
        )
    return out
