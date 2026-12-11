# Wiremit transfers service

Customers send money in USD to recipients they have saved.

## Folders

- `api/`: the FastAPI service, its tests and its Dockerfile. Inside `api/app/`:
  - `routes/`: the endpoints.
  - `schemas/`: input checks.
  - `services/`: the work, such as the fee calculation and saving transfers.
  - `models.py`: the three tables.
  - `config.py`: transfer limits and fee settings.
  - `database.py`: the database connection.
- `mobile/`: a Flutter app for the service. The brief doesn't ask for it; see [its README](mobile/README.md).
- `db/`: `schema.sql`, `sample_data.sql` and `queries.sql`.
- `docs/`: [research and decisions](docs/research.md).

## Start the service

You need Docker with Docker Compose. The commands below are written for Linux and macOS. On Windows,
run them in WSL or Git Bash.

```bash
cp .env.example .env
```

```bash
docker compose up --build
```

This starts PostgreSQL, loads `db/schema.sql` and `db/sample_data.sql`, then starts the API.
Check it at http://localhost:8000/health. The interactive API pages are at http://localhost:8000/docs.

To start again from an empty database, with fresh sample dates:

```bash
docker compose down -v
```

## Endpoints

| Request | What it does | Errors |
| --- | --- | --- |
| `GET /health` | Checks the service and its database | `503` |
| `POST /transfers` | Creates a `PENDING` transfer, returns `201` | `400` |
| `GET /transfers/{id}` | Shows one transfer | `404` |
| `PATCH /transfers/{id}/cancel` | Cancels a pending transfer | `404`, `409` |
| `GET /customers/{id}/transfers` | Lists newest first, optional `?status=PAID` | `400`, `404` |

The mobile app also uses `GET /customers`, `GET` and `POST /customers/{id}/recipients`,
`PATCH /customers/{id}/recipients/{recipientId}`, `GET /transfer-limits` and `POST /transfers/quote`.

Create a transfer:

```bash
curl -X POST http://localhost:8000/transfers -H 'Content-Type: application/json' -d '{"customerId": 1, "recipientId": 1, "amount": "100.00"}'
```

An invalid request names each field that is wrong:

```json
{"detail": {"amount": ["amount must be between 10.00 and 1000.00."]}}
```

## Run the three queries

With the service running:

```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < db/queries.sql
```

## Run the tests

You need [uv](https://docs.astral.sh/uv/) and the database running with the sample data. Tests undo what they write.

```bash
docker compose up -d db
```

```bash
uv run --directory api --env-file ../.env python -m unittest discover -v
```

GitHub Actions runs the same tests on every push.

## Assumptions

- Monthly totals count `PENDING` and `PAID` transfers. Cancelled and failed transfers sent no money.
- A month starts at midnight on the 1st, Harare time.
- A recipient belongs to one customer. The database stops a customer sending to another customer's recipient.
- The fee is rounded to the nearest cent, with half a cent rounding up.

- Money is returned as text, such as `"103.00"`, so that no program rounds it as a float.
- There is no sign-in, as the brief doesn't ask for one.
