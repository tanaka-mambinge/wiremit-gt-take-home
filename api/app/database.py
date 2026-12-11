from sqlalchemy import create_engine, text

from app.config import Settings

engine = create_engine(
    Settings().database_url,
    pool_pre_ping=True,
    connect_args={"connect_timeout": 3},
)


def check_database(engine):
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))
