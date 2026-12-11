from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker

from app.config import Settings

engine = create_engine(
    Settings().database_url,
    pool_pre_ping=True,
    connect_args={"connect_timeout": 3},
)

SessionFactory = sessionmaker(engine, expire_on_commit=False)


def get_session():
    return SessionFactory()


def check_database(engine):
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))
