"""API d'orchestration de l'assistant de service client (squelette C-01).

Le flux complet (masquage, classement, RAG, LLM, filtre) arrive avec C-12.
"""

import psycopg
from fastapi import FastAPI, HTTPException

from src.api.config import settings

app = FastAPI(
    title="Assistant service client Nérola Énergie",
    version="0.1.0",
    description="Projet pédagogique : organisation et données fictives.",
)


@app.get("/health")
def health() -> dict:
    """L'API répond."""
    return {"status": "ok"}


@app.get("/health/db")
def health_db() -> dict:
    """La base répond et l'extension pgvector est installée."""
    if not settings.database_url:
        raise HTTPException(status_code=503, detail="DATABASE_URL non configurée")
    try:
        with psycopg.connect(settings.database_url, connect_timeout=3) as conn:
            row = conn.execute(
                "SELECT extversion FROM pg_extension WHERE extname = 'vector'"
            ).fetchone()
    except psycopg.Error:
        # Pas de détail technique dans la réponse : il pourrait exposer l'hôte ou le compte.
        raise HTTPException(status_code=503, detail="base indisponible")
    if row is None:
        raise HTTPException(status_code=503, detail="extension pgvector absente")
    return {"status": "ok", "pgvector": row[0]}
