from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.routes import customers, health, transfers

app = FastAPI(title="Wiremit Transfers API")
app.include_router(health.router)
app.include_router(transfers.router)
app.include_router(customers.router)


# broken JSON or a non-number ID: FastAPI would say 422, the brief wants 400
@app.exception_handler(RequestValidationError)
def invalid_request(request: Request, error: RequestValidationError):
    detail = {}
    for problem in error.errors():
        if problem["loc"][0] == "body":
            detail["body"] = ["Send a valid JSON object."]
        else:
            detail[str(problem["loc"][-1])] = [problem["msg"]]
    return JSONResponse(status_code=400, content={"detail": detail})
