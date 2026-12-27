from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    database_url: str
    jwt_secret: str
    access_token_minutes: int = 30
    refresh_token_days: int = 30
    pin_bcrypt_rounds: int = 12
    transfer_fee_pct: float = 0.5
    transfer_fee_min: float = 0.0
    algorithm: str = "HS256"
    demo_deposit_max: int = 10000

    class Config:
        env_file = ".env"

settings = Settings()
