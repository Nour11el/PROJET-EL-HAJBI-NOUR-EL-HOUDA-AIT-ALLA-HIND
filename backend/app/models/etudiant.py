from sqlalchemy import ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class Etudiant(Base):
    __tablename__ = "etudiant"

    id_etudiant: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    nom: Mapped[str] = mapped_column(String(50))
    prenom: Mapped[str] = mapped_column(String(50))
    id_filiere: Mapped[int] = mapped_column(ForeignKey("filiere.id_filiere", ondelete="RESTRICT"))

    filiere: Mapped["Filiere"] = relationship("Filiere", back_populates="etudiants")
    presences: Mapped[list["Presence"]] = relationship("Presence", back_populates="etudiant")
