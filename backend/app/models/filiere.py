from sqlalchemy import String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class Filiere(Base):
    __tablename__ = "filiere"

    id_filiere: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    nom_filiere: Mapped[str] = mapped_column(String(100))

    etudiants: Mapped[list["Etudiant"]] = relationship("Etudiant", back_populates="filiere")
    modules: Mapped[list["Module"]] = relationship("Module", back_populates="filiere")
    seances: Mapped[list["Seance"]] = relationship("Seance", back_populates="filiere")
