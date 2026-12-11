from fastapi import FastAPI, HTTPException
from sqlalchemy.exc import SQLAlchemyError

from app.database import check_database, engine

app = FastAPI(title="Wiremit Transfers API")


@app.get("/health")
def health():
    try:
        check_database(engine)
    except SQLAlchemyError as error:
        raise HTTPException(503, "The database can't be reached.") from error
    return {"status": "ok"}
