from sqlalchemy import ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class Module(Base):
    __tablename__ = "module"

    id_module: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    nom_module: Mapped[str] = mapped_column(String(100))
    id_filiere: Mapped[int] = mapped_column(ForeignKey("filiere.id_filiere", ondelete="RESTRICT"))

    filiere: Mapped["Filiere"] = relationship("Filiere", back_populates="modules")
    seances: Mapped[list["Seance"]] = relationship("Seance", back_populates="module")
