from app.schemas.auth import LoginRequest, Token, UserOut
from app.schemas.etudiant import EtudiantCreate, EtudiantOut, EtudiantUpdate
from app.schemas.filiere import FiliereCreate, FiliereOut, FiliereUpdate
from app.schemas.module import ModuleCreate, ModuleOut, ModuleUpdate
from app.schemas.presence import (
    PresenceBulkIn,
    PresenceCreate,
    PresenceOut,
    PresenceUpdate,
)
from app.schemas.professeur import ProfesseurCreate, ProfesseurOut, ProfesseurUpdate
from app.schemas.seance import SeanceCreate, SeanceOut, SeanceUpdate
from app.schemas.stats import (
    DashboardStats,
    EtudiantPresenceStats,
    FiliereStats,
    ModuleStats,
    PeriodStats,
)

__all__ = [
    "LoginRequest",
    "Token",
    "UserOut",
    "EtudiantCreate",
    "EtudiantOut",
    "EtudiantUpdate",
    "FiliereCreate",
    "FiliereOut",
    "FiliereUpdate",
    "ModuleCreate",
    "ModuleOut",
    "ModuleUpdate",
    "PresenceBulkIn",
    "PresenceCreate",
    "PresenceOut",
    "PresenceUpdate",
    "ProfesseurCreate",
    "ProfesseurOut",
    "ProfesseurUpdate",
    "SeanceCreate",
    "SeanceOut",
    "SeanceUpdate",
    "DashboardStats",
    "EtudiantPresenceStats",
    "FiliereStats",
    "ModuleStats",
    "PeriodStats",
]
