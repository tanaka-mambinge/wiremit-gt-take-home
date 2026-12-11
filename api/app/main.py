from fastapi import FastAPI

from app.routes import health

app = FastAPI(title="Wiremit Transfers API")
app.include_router(health.router)
