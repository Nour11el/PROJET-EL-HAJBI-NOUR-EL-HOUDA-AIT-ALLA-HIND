from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from app.models.etudiant import Etudiant
from app.models.presence import Presence, StatutPresence
from app.models.seance import Seance
from app.schemas.presence import PresenceBulkIn, PresenceCreate, PresenceUpdate


def get(db: Session, id_presence: int) -> Presence | None:
    return db.get(Presence, id_presence)


def get_by_seance_etudiant(db: Session, id_seance: int, id_etudiant: int) -> Presence | None:
    return db.scalar(
        select(Presence).where(
            Presence.id_seance == id_seance,
            Presence.id_etudiant == id_etudiant,
        )
    )


def list_for_seance(db: Session, id_seance: int) -> list[Presence]:
    stmt = (
        select(Presence)
        .options(joinedload(Presence.etudiant), joinedload(Presence.seance).joinedload(Seance.module))
        .where(Presence.id_seance == id_seance)
        .order_by(Presence.id_etudiant)
    )
    return list(db.scalars(stmt).unique().all())


def list_for_etudiant(db: Session, id_etudiant: int) -> list[Presence]:
    stmt = (
        select(Presence)
        .join(Presence.seance)
        .options(joinedload(Presence.seance).joinedload(Seance.module))
        .where(Presence.id_etudiant == id_etudiant)
        .order_by(Seance.date_seance.desc())
    )
    return list(db.scalars(stmt).unique().all())


def create(db: Session, obj: PresenceCreate) -> Presence:
    seance = db.get(Seance, obj.id_seance)
    etu = db.get(Etudiant, obj.id_etudiant)
    if not seance or not etu or etu.id_filiere != seance.id_filiere:
        raise ValueError("L'étudiant doit appartenir à la filière de la séance")
    row = Presence(**obj.model_dump())
    db.add(row)
    db.commit()
    db.refresh(row)
    return row


def update(db: Session, id_presence: int, obj: PresenceUpdate) -> Presence | None:
    row = get(db, id_presence)
    if not row:
        return None
    data = obj.model_dump(exclude_unset=True)
    for k, v in data.items():
        setattr(row, k, v)
    db.commit()
    db.refresh(row)
    return row


def delete(db: Session, id_presence: int) -> bool:
    row = get(db, id_presence)
    if not row:
        return False
    db.delete(row)
    db.commit()
    return True


def upsert_bulk_for_seance(db: Session, id_seance: int, bulk: PresenceBulkIn) -> list[Presence]:
    seance = db.get(Seance, id_seance)
    if not seance:
        raise ValueError("Séance introuvable")
    etudiants_filiere = db.scalars(select(Etudiant.id_etudiant).where(Etudiant.id_filiere == seance.id_filiere)).all()
    allowed = set(etudiants_filiere)
    out: list[Presence] = []
    for item in bulk.items:
        if item.id_etudiant not in allowed:
            raise ValueError(f"Étudiant {item.id_etudiant} n'appartient pas à la filière de la séance")
        existing = get_by_seance_etudiant(db, id_seance, item.id_etudiant)
        if existing:
            existing.statut = item.statut
            existing.commentaire = item.commentaire
            db.add(existing)
            out.append(existing)
        else:
            row = Presence(
                id_seance=id_seance,
                id_etudiant=item.id_etudiant,
                statut=item.statut,
                commentaire=item.commentaire,
            )
            db.add(row)
            out.append(row)
    db.commit()
    for r in out:
        db.refresh(r)
    return out


def count(db: Session) -> int:
    return db.scalar(select(func.count()).select_from(Presence)) or 0


def mark_etudiant_present_qr(db: Session, id_seance: int, id_etudiant: int) -> Presence:
    """Pointage présent via scan QR : vérifie la filière et crée ou met à jour la ligne."""
    seance = db.get(Seance, id_seance)
    etu = db.get(Etudiant, id_etudiant)
    if not seance or not etu:
        raise ValueError("Séance ou étudiant introuvable")
    if etu.id_filiere != seance.id_filiere:
        raise ValueError("Cette séance ne correspond pas à votre filière")
    row = get_by_seance_etudiant(db, id_seance, id_etudiant)
    if row:
        row.statut = StatutPresence.Present
        if not row.commentaire or not str(row.commentaire).strip():
            row.commentaire = "Pointage QR"
        db.add(row)
    else:
        row = Presence(
            id_seance=id_seance,
            id_etudiant=id_etudiant,
            statut=StatutPresence.Present,
            commentaire="Pointage QR",
        )
        db.add(row)
    db.commit()
    db.refresh(row)
    row = db.scalar(
        select(Presence)
        .options(joinedload(Presence.etudiant), joinedload(Presence.seance).joinedload(Seance.module))
        .where(Presence.id_presence == row.id_presence)
    )
    assert row
    return row


def count_statuts_for_etudiant(db: Session, id_etudiant: int) -> dict[str, int]:
    rows = db.execute(
        select(Presence.statut, func.count())
        .where(Presence.id_etudiant == id_etudiant)
        .group_by(Presence.statut)
    ).all()
    base = {s.value: 0 for s in StatutPresence}
    for st, c in rows:
        base[st.value] = int(c)
    return base
