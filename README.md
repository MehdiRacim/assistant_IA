# Assistant IA de service client : Nérola Énergie (projet 6)

Projet de groupe du cours « Souveraineté et sécurité de la donnée », M2 Data Engineer 2026-2027. Organisation et données entièrement fictives.

| Dossier | Contenu |
| --- | --- |
| [docs/](docs/README.md) | Cours, pilotage (plan, backlog), cahiers des charges, livrables du dossier |
| [data/](data/) | Jeu de conversations fictives et son data stamp |

Point d'entrée : [docs/pilotage/backlog.md](docs/pilotage/backlog.md).

## Lancer le projet

Prérequis : Docker et Docker Compose. Python 3.12 ou plus pour travailler hors Docker.

```bash
cp .env.example .env          # puis changer POSTGRES_PASSWORD
docker compose up --build
```

| URL | Ce qu'elle vérifie |
| --- | --- |
| http://localhost:8000/health | L'API répond |
| http://localhost:8000/health/db | La base répond et pgvector est installé |
| http://localhost:8000/docs | Documentation interactive de l'API |

L'API et la base n'écoutent que sur `127.0.0.1`. Les scripts de `sql/` s'exécutent au **premier** démarrage de la base ; pour les rejouer, supprimer le volume avec `docker compose down -v` (cela efface les données locales).

### Hors Docker

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
pytest                                   # tests
uvicorn src.api.main:app --reload        # API seule, base via docker compose up db
```
