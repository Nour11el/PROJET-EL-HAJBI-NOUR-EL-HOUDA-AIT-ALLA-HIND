from collections.abc import Generator

from sqlalchemy import create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.core.config import get_settings


def _database_url_for_engine(url: str) -> str:
    """Utilise le pilote psycopg v3 (évite UnicodeDecodeError fréquents avec psycopg2 sous Windows)."""
    if url.startswith("postgresql://") and "+psycopg" not in url and "+psycopg2" not in url:
        return url.replace("postgresql://", "postgresql+psycopg://", 1)
    return url


settings = get_settings()
_url = _database_url_for_engine(settings.database_url)
_connect_args: dict = {}
if "postgresql" in _url:
    # Évite les noms accentués cassés (mojibake) côté client PostgreSQL.
    _connect_args["options"] = "-c client_encoding=UTF8"
engine = create_engine(_url, pool_pre_ping=True, connect_args=_connect_args)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def get_db() -> Generator[Session, None, None]:
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
