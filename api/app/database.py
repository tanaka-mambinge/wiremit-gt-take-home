from sqlalchemy import URL, create_engine, text
from sqlalchemy.orm import sessionmaker

from app.config import Settings


def database_url(settings):
    # URL.create escapes the password, so characters like @ are safe
    return URL.create(
        "postgresql+psycopg",
        username=settings.postgres_user,
        password=settings.postgres_password,
        host=settings.postgres_host,
        port=settings.postgres_port,
        database=settings.postgres_db,
    )


engine = create_engine(
    database_url(Settings()),
    pool_pre_ping=True,
    connect_args={"connect_timeout": 3},
)

SessionFactory = sessionmaker(engine, expire_on_commit=False)


def get_session():
    return SessionFactory()


def check_database(engine):
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))
