"""Jetons signés HMAC : séance (legacy retiré côté API) et profil étudiant."""

from __future__ import annotations

import base64
import hashlib
import hmac
import time


def create_seance_qr_token(id_seance: int, secret: str, ttl_seconds: int = 7200) -> tuple[str, int]:
    """Retourne (token_base64url, timestamp_expiration_unix)."""
    exp = int(time.time()) + ttl_seconds
    payload = f"{id_seance}:{exp}"
    sig = hmac.new(secret.encode("utf-8"), payload.encode("utf-8"), hashlib.sha256).hexdigest()
    raw = f"{payload}:{sig}"
    token = base64.urlsafe_b64encode(raw.encode("utf-8")).decode("ascii").rstrip("=")
    return token, exp


def verify_seance_qr_token(token: str, secret: str) -> tuple[int | None, str | None]:
    """Retourne (id_seance, None) ou (None, message_erreur)."""
    try:
        pad = "=" * (-len(token) % 4)
        raw = base64.urlsafe_b64decode(token + pad).decode("utf-8")
        parts = raw.split(":", 2)
        if len(parts) != 3:
            return None, "Format de jeton invalide"
        id_seance_s, exp_s, sig = parts
        id_seance = int(id_seance_s)
        exp = int(exp_s)
        payload = f"{id_seance}:{exp}"
        expected = hmac.new(secret.encode("utf-8"), payload.encode("utf-8"), hashlib.sha256).hexdigest()
        if not hmac.compare_digest(expected, sig):
            return None, "Signature invalide"
        if int(time.time()) > exp:
            return None, "QR expiré — demandez un nouveau code au professeur"
        return id_seance, None
    except (ValueError, UnicodeDecodeError) as e:
        return None, f"Jeton illisible: {e}"


def create_etudiant_qr_token(id_etudiant: int, secret: str, ttl_seconds: int = 31536000) -> tuple[str, int]:
    """QR profil étudiant : contient e:id_etudiant:expiration (≈ 1 an par défaut)."""
    exp = int(time.time()) + ttl_seconds
    payload = f"e:{id_etudiant}:{exp}"
    sig = hmac.new(secret.encode("utf-8"), payload.encode("utf-8"), hashlib.sha256).hexdigest()
    raw = f"{payload}:{sig}"
    token = base64.urlsafe_b64encode(raw.encode("utf-8")).decode("ascii").rstrip("=")
    return token, exp


def verify_etudiant_qr_token(token: str, secret: str) -> tuple[int | None, str | None]:
    """Retourne (id_etudiant, None) ou (None, message_erreur)."""
    try:
        pad = "=" * (-len(token) % 4)
        raw = base64.urlsafe_b64decode(token + pad).decode("utf-8")
        parts = raw.rsplit(":", 1)
        if len(parts) != 2:
            return None, "Format de jeton invalide"
        body, sig = parts
        body_parts = body.split(":")
        if len(body_parts) != 3 or body_parts[0] != "e":
            return None, "Ce n’est pas un QR étudiant"
        _, id_etu_s, exp_s = body_parts
        id_etudiant = int(id_etu_s)
        exp = int(exp_s)
        payload = f"e:{id_etudiant}:{exp}"
        expected = hmac.new(secret.encode("utf-8"), payload.encode("utf-8"), hashlib.sha256).hexdigest()
        if not hmac.compare_digest(expected, sig):
            return None, "Signature invalide"
        if int(time.time()) > exp:
            return None, "QR expiré — régénérez depuis l’espace professeur"
        return id_etudiant, None
    except (ValueError, UnicodeDecodeError) as e:
        return None, f"Jeton illisible: {e}"
