
import os
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "BEAS API"
    api_v1_prefix: str = "/api/v1"
    cors_origins: str = "http://localhost:4200"

    appwrite_endpoint: str = "https://cloud.appwrite.io/v1"
    appwrite_project_id: str = "6b27fc1b00153cd29a08"

    database_url: str = ""
    migrations_database_url: str = ""

    eligibility_months: int = 4
    timezone: str = "Asia/Colombo"
    firebase_credentials_path: str = ""

    model_config = SettingsConfigDict(
        env_file=".env",
        extra="ignore"
    )

    def validate_security(self) -> None:
        if os.getenv("TESTING") == "1":
            return

        if not self.appwrite_project_id or self.appwrite_project_id.startswith("replace-"):
            raise RuntimeError("Set APPWRITE_PROJECT_ID in api/.env")

        if not self.appwrite_endpoint.startswith("https://"):
            raise RuntimeError("APPWRITE_ENDPOINT must use HTTPS")

        if not self.database_url:
            raise RuntimeError(
                "Set DATABASE_URL to the Neon PostgreSQL connection string"
            )


# Create settings object
settings = Settings()
