import os

from sqlalchemy import create_engine, text

engine = create_engine(
    os.environ["DATABASE_URL"],
    pool_pre_ping=True,
    connect_args={"connect_timeout": 3},
)


def check_database(engine):
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))
