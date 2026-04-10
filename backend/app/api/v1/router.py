from fastapi import APIRouter

from app.api.v1 import auth, etudiant_portal, etudiants, filieres, modules, presences, prof_portal, professeurs, public_api, seances, stats

api_router = APIRouter(prefix="/api/v1")
api_router.include_router(auth.router)
api_router.include_router(public_api.router)
api_router.include_router(filieres.router)
api_router.include_router(modules.router)
api_router.include_router(professeurs.router)
api_router.include_router(etudiants.router)
api_router.include_router(seances.router)
api_router.include_router(presences.router)
api_router.include_router(stats.router)
api_router.include_router(prof_portal.router)
api_router.include_router(etudiant_portal.router)
