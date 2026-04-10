from datetime import date

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.etudiant import Etudiant
from app.models.filiere import Filiere
from app.models.module import Module
from app.models.presence import Presence, StatutPresence
from app.models.seance import Seance
from app.schemas.portal import EtudiantStatsProfOut, ModuleStatsEtudiantOut, ModuleStatsProfOut
from app.schemas.stats import (
    DashboardStats,
    EtudiantPresenceStats,
    FiliereStats,
    ModuleStats,
    PeriodStats,
)


def _taux(nb_presentes: int, total: int) -> float:
    if total <= 0:
        return 0.0
    return round(100.0 * nb_presentes / total, 2)


def dashboard(db: Session) -> DashboardStats:
    from app.crud import filiere as crud_f
    from app.crud import module as crud_m
    from app.crud import presence as crud_p
    from app.crud import professeur as crud_pr
    from app.crud import seance as crud_s
    from app.crud import etudiant as crud_e

    return DashboardStats(
        nb_professeurs=crud_pr.count(db),
        nb_modules=crud_m.count(db),
        nb_filieres=crud_f.count(db),
        nb_etudiants=crud_e.count(db),
        nb_seances=crud_s.count(db),
        nb_presences=crud_p.count(db),
    )


def stats_prof_par_module(db: Session, id_prof: int) -> list[ModuleStatsProfOut]:
    """Pour chaque module où le professeur a des séances : agrégat des lignes de présence."""
    mods = db.execute(
        select(Module.id_module, Module.nom_module, func.count(Seance.id_seance))
        .join(Seance, Seance.id_module == Module.id_module)
        .where(Seance.id_prof == id_prof)
        .group_by(Module.id_module, Module.nom_module)
    ).all()
    out: list[ModuleStatsProfOut] = []
    for id_mod, nom, nb_seances in mods:
        rows = db.execute(
            select(Presence.statut, func.count())
            .join(Seance, Presence.id_seance == Seance.id_seance)
            .where(Seance.id_prof == id_prof, Seance.id_module == id_mod)
            .group_by(Presence.statut)
        ).all()
        counts: dict[str, int] = {s.value: 0 for s in StatutPresence}
        for st, c in rows:
            counts[st.value] = int(c)
        total = sum(counts.values())
        nb_ok = (
            counts[StatutPresence.Present.value]
            + counts[StatutPresence.Retard.value]
            + counts[StatutPresence.Justifie.value]
        )
        taux = _taux(nb_ok, total) if total else 0.0
        out.append(
            ModuleStatsProfOut(
                id_module=int(id_mod),
                nom_module=str(nom),
                nb_seances=int(nb_seances),
                nb_presences=total,
                nb_present=counts[StatutPresence.Present.value],
                nb_absent=counts[StatutPresence.Absent.value],
                nb_retard=counts[StatutPresence.Retard.value],
                nb_justifie=counts[StatutPresence.Justifie.value],
                taux_presence_pct=taux,
            )
        )
    return sorted(out, key=lambda x: x.nom_module)


def stats_prof_etudiants(db: Session, id_prof: int, id_module: int | None = None) -> list[EtudiantStatsProfOut]:
    """Par étudiant : présences sur toutes les séances du prof (filtrage module optionnel)."""
    stmt = (
        select(Etudiant.id_etudiant, Etudiant.nom, Etudiant.prenom, Presence.statut, func.count())
        .join(Presence, Presence.id_etudiant == Etudiant.id_etudiant)
        .join(Seance, Presence.id_seance == Seance.id_seance)
        .where(Seance.id_prof == id_prof)
    )
    if id_module is not None:
        stmt = stmt.where(Seance.id_module == id_module)
    stmt = stmt.group_by(Etudiant.id_etudiant, Etudiant.nom, Etudiant.prenom, Presence.statut)
    rows = db.execute(stmt).all()
    agg: dict[int, dict] = {}
    for id_e, nom, prenom, st, c in rows:
        if id_e not in agg:
            agg[id_e] = {
                "nom": nom,
                "prenom": prenom,
                **{s.value: 0 for s in StatutPresence},
            }
        agg[id_e][st.value] = int(c)
    out: list[EtudiantStatsProfOut] = []
    for id_e, d in agg.items():
        counts = {s.value: int(d[s.value]) for s in StatutPresence}
        total = sum(counts.values())
        nb_ok = (
            counts[StatutPresence.Present.value]
            + counts[StatutPresence.Retard.value]
            + counts[StatutPresence.Justifie.value]
        )
        taux = _taux(nb_ok, total) if total else 0.0
        out.append(
            EtudiantStatsProfOut(
                id_etudiant=int(id_e),
                nom=str(d["nom"]),
                prenom=str(d["prenom"]),
                nb_present=counts[StatutPresence.Present.value],
                nb_absent=counts[StatutPresence.Absent.value],
                nb_retard=counts[StatutPresence.Retard.value],
                nb_justifie=counts[StatutPresence.Justifie.value],
                nb_presences=total,
                taux_presence_pct=taux,
            )
        )
    return sorted(out, key=lambda x: (x.nom, x.prenom))


def stats_etudiant_par_module(db: Session, id_etudiant: int) -> list[ModuleStatsEtudiantOut]:
    """Pour chaque module ayant des séances dans la filière de l’étudiant : stats de ses présences."""
    etu = db.get(Etudiant, id_etudiant)
    if not etu:
        return []
    mods = db.execute(
        select(Module.id_module, Module.nom_module, func.count(Seance.id_seance))
        .join(Seance, Seance.id_module == Module.id_module)
        .where(Seance.id_filiere == etu.id_filiere)
        .group_by(Module.id_module, Module.nom_module)
    ).all()
    out: list[ModuleStatsEtudiantOut] = []
    for id_mod, nom, nb_seances_mod in mods:
        rows = db.execute(
            select(Presence.statut, func.count())
            .join(Seance, Presence.id_seance == Seance.id_seance)
            .where(Presence.id_etudiant == id_etudiant, Seance.id_module == id_mod)
            .group_by(Presence.statut)
        ).all()
        counts: dict[str, int] = {s.value: 0 for s in StatutPresence}
        for st, c in rows:
            counts[st.value] = int(c)
        total = sum(counts.values())
        nb_ok = counts[StatutPresence.Present.value] + counts[StatutPresence.Retard.value] + counts[
            StatutPresence.Justifie.value
        ]
        taux = _taux(nb_ok, total) if total else 0.0
        out.append(
            ModuleStatsEtudiantOut(
                id_module=int(id_mod),
                nom_module=str(nom),
                nb_seances_module_filiere=int(nb_seances_mod),
                nb_presences_enregistrees=total,
                nb_present=counts[StatutPresence.Present.value],
                nb_absent=counts[StatutPresence.Absent.value],
                nb_retard=counts[StatutPresence.Retard.value],
                nb_justifie=counts[StatutPresence.Justifie.value],
                taux_presence_pct=taux,
            )
        )
    return sorted(out, key=lambda x: x.nom_module)


def stats_etudiant(db: Session, id_etudiant: int) -> EtudiantPresenceStats | None:
    etu = db.get(Etudiant, id_etudiant)
    if not etu:
        return None
    total_seances = db.scalar(
        select(func.count()).select_from(Seance).where(Seance.id_filiere == etu.id_filiere)
    ) or 0
    counts = {s.value: 0 for s in StatutPresence}
    rows = db.execute(
        select(Presence.statut, func.count()).where(Presence.id_etudiant == id_etudiant).group_by(Presence.statut)
    ).all()
    for st, c in rows:
        counts[st.value] = int(c)
    total_pres = sum(counts.values())
    nb_present = counts[StatutPresence.Present.value] + counts[StatutPresence.Retard.value] + counts[
        StatutPresence.Justifie.value
    ]
    taux = _taux(nb_present, total_pres) if total_pres else 0.0
    return EtudiantPresenceStats(
        id_etudiant=id_etudiant,
        total_seances_filiere=int(total_seances),
        total_presences=total_pres,
        nb_present=counts[StatutPresence.Present.value],
        nb_absent=counts[StatutPresence.Absent.value],
        nb_retard=counts[StatutPresence.Retard.value],
        nb_justifie=counts[StatutPresence.Justifie.value],
        taux_presence_pct=taux,
    )


def stats_by_filiere(db: Session) -> list[FiliereStats]:
    filieres = db.scalars(select(Filiere).order_by(Filiere.nom_filiere)).all()
    out: list[FiliereStats] = []
    for f in filieres:
        nb_etu = db.scalar(select(func.count()).select_from(Etudiant).where(Etudiant.id_filiere == f.id_filiere)) or 0
        nb_sea = db.scalar(select(func.count()).select_from(Seance).where(Seance.id_filiere == f.id_filiere)) or 0
        nb_pres = (
            db.scalar(
                select(func.count())
                .select_from(Presence)
                .join(Seance, Presence.id_seance == Seance.id_seance)
                .where(Seance.id_filiere == f.id_filiere)
            )
            or 0
        )
        nb_ok = (
            db.scalar(
                select(func.count())
                .select_from(Presence)
                .join(Seance, Presence.id_seance == Seance.id_seance)
                .where(
                    Seance.id_filiere == f.id_filiere,
                    Presence.statut.in_(
                        [StatutPresence.Present, StatutPresence.Retard, StatutPresence.Justifie]
                    ),
                )
            )
            or 0
        )
        out.append(
            FiliereStats(
                id_filiere=f.id_filiere,
                nom_filiere=f.nom_filiere,
                nb_etudiants=int(nb_etu),
                nb_seances=int(nb_sea),
                nb_presences=int(nb_pres),
                taux_presence_pct=_taux(nb_ok, nb_pres),
            )
        )
    return out


def stats_by_module(db: Session) -> list[ModuleStats]:
    mods = db.scalars(select(Module).order_by(Module.nom_module)).all()
    out: list[ModuleStats] = []
    for m in mods:
        nb_sea = db.scalar(select(func.count()).select_from(Seance).where(Seance.id_module == m.id_module)) or 0
        nb_pres = (
            db.scalar(
                select(func.count())
                .select_from(Presence)
                .join(Seance, Presence.id_seance == Seance.id_seance)
                .where(Seance.id_module == m.id_module)
            )
            or 0
        )
        nb_ok = (
            db.scalar(
                select(func.count())
                .select_from(Presence)
                .join(Seance, Presence.id_seance == Seance.id_seance)
                .where(
                    Seance.id_module == m.id_module,
                    Presence.statut.in_(
                        [StatutPresence.Present, StatutPresence.Retard, StatutPresence.Justifie]
                    ),
                )
            )
            or 0
        )
        out.append(
            ModuleStats(
                id_module=m.id_module,
                nom_module=m.nom_module,
                nb_seances=int(nb_sea),
                nb_presences=int(nb_pres),
                taux_presence_pct=_taux(nb_ok, nb_pres),
            )
        )
    return out


def stats_period(db: Session, date_debut: date, date_fin: date) -> PeriodStats:
    nb_sea = (
        db.scalar(
            select(func.count()).select_from(Seance).where(Seance.date_seance.between(date_debut, date_fin))
        )
        or 0
    )
    nb_pres = (
        db.scalar(
            select(func.count())
            .select_from(Presence)
            .join(Seance, Presence.id_seance == Seance.id_seance)
            .where(Seance.date_seance.between(date_debut, date_fin))
        )
        or 0
    )
    nb_ok = (
        db.scalar(
            select(func.count())
            .select_from(Presence)
            .join(Seance, Presence.id_seance == Seance.id_seance)
            .where(
                Seance.date_seance.between(date_debut, date_fin),
                Presence.statut.in_([StatutPresence.Present, StatutPresence.Retard, StatutPresence.Justifie]),
            )
        )
        or 0
    )
    return PeriodStats(
        date_debut=date_debut.isoformat(),
        date_fin=date_fin.isoformat(),
        nb_seances=int(nb_sea),
        nb_presences=int(nb_pres),
        taux_presence_pct=_taux(nb_ok, nb_pres),
    )
