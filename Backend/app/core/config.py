from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    APP_NAME: str = 'Clinica Integral API'
    APP_ENV: str = 'development'
    APP_DEBUG: bool = True
    API_PREFIX: str = '/api'

    JWT_SECRET: str = 'CAMBIAR_ESTA_LLAVE'
    JWT_ALGORITHM: str = 'HS256'
    JWT_EXPIRE_MINUTES: int = 60

    DB_HOST: str = 'localhost'
    DB_PORT: int = 1433
    DB_NAME: str = 'ClinicaIntegralOLTP'
    DB_USER: str = 'sa'
    DB_PASSWORD: str = 'Clinica_2026_Sql!'
    DB_DRIVER: str = 'ODBC Driver 18 for SQL Server'

    model_config = SettingsConfigDict(env_file='.env', extra='ignore')


settings = Settings()
