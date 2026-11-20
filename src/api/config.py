"""Configuration lue depuis les variables d'environnement (fichier .env en local)."""

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    # Aucune valeur par défaut : les identifiants ne sont jamais écrits dans le code.
    database_url: str | None = None


settings = Settings()
