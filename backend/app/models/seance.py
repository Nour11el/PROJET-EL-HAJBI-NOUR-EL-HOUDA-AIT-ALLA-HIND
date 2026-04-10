from datetime import date, time

from sqlalchemy import Date, ForeignKey, Time
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class Seance(Base):
    __tablename__ = "seance"

    id_seance: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    date_seance: Mapped[date] = mapped_column(Date)
    heure_debut: Mapped[time] = mapped_column(Time)
    heure_fin: Mapped[time] = mapped_column(Time)
    id_prof: Mapped[int] = mapped_column(ForeignKey("professeur.id_prof", ondelete="RESTRICT"))
    id_module: Mapped[int] = mapped_column(ForeignKey("module.id_module", ondelete="RESTRICT"))
    id_filiere: Mapped[int] = mapped_column(ForeignKey("filiere.id_filiere", ondelete="RESTRICT"))

    professeur: Mapped["Professeur"] = relationship("Professeur", back_populates="seances")
    module: Mapped["Module"] = relationship("Module", back_populates="seances")
    filiere: Mapped["Filiere"] = relationship("Filiere", back_populates="seances")
    presences: Mapped[list["Presence"]] = relationship(
        "Presence", back_populates="seance", cascade="all, delete-orphan"
    )
