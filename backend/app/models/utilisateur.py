from sqlalchemy import ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class Utilisateur(Base):
    __tablename__ = "utilisateur"

    id_utilisateur: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    email: Mapped[str] = mapped_column(String(100), unique=True)
    password_hash: Mapped[str] = mapped_column(String(255))
    nom_complet: Mapped[str | None] = mapped_column(String(100), nullable=True)
    role: Mapped[str] = mapped_column(String(20), default="admin")
    id_prof: Mapped[int | None] = mapped_column(ForeignKey("professeur.id_prof", ondelete="SET NULL"), nullable=True)
    id_etudiant: Mapped[int | None] = mapped_column(ForeignKey("etudiant.id_etudiant", ondelete="SET NULL"), nullable=True)
