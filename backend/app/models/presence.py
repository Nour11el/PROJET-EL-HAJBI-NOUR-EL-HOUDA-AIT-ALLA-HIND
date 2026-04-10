import enum

from sqlalchemy import ForeignKey, Text
from sqlalchemy.dialects.postgresql import ENUM as PG_ENUM
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class StatutPresence(str, enum.Enum):
    Present = "Present"
    Absent = "Absent"
    Retard = "Retard"
    Justifie = "Justifie"


statut_presence_type = PG_ENUM(
    StatutPresence,
    name="statut_presence",
    create_type=False,
    values_callable=lambda x: [e.value for e in x],
)


class Presence(Base):
    __tablename__ = "presence"

    id_presence: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    id_seance: Mapped[int] = mapped_column(ForeignKey("seance.id_seance", ondelete="CASCADE"))
    id_etudiant: Mapped[int] = mapped_column(ForeignKey("etudiant.id_etudiant", ondelete="CASCADE"))
    statut: Mapped[StatutPresence] = mapped_column(statut_presence_type, default=StatutPresence.Absent)
    commentaire: Mapped[str | None] = mapped_column(Text, nullable=True)

    seance: Mapped["Seance"] = relationship("Seance", back_populates="presences")
    etudiant: Mapped["Etudiant"] = relationship("Etudiant", back_populates="presences")
