# Wiremit transfers service

Customers send money in USD to recipients they have saved.

## Folders

- `api/`: the FastAPI service, its tests and its Dockerfile. Inside `api/app/`:
  - `routes/`: the endpoints.
  - `services/`: business rules, such as the fee calculation.
  - `config.py`: transfer limits and fee settings.
  - `database.py`: the database connection.
- `db/`: `schema.sql`, `sample_data.sql` and `queries.sql`.

## Start the service

You need Docker with Docker Compose.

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

## Run the three queries

With the service running:

```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < db/queries.sql
```

## Run the tests

You need [uv](https://docs.astral.sh/uv/) and the database running.

```bash
docker compose up -d db
```

```bash
DATABASE_URL=postgresql+psycopg://wiremit:local-only-password@localhost:5432/wiremit uv run --directory api python -m unittest discover -v
```

GitHub Actions runs the same tests on every push.

## Assumptions

- Monthly totals count `PENDING` and `PAID` transfers. Cancelled and failed transfers sent no money.
- A month starts at midnight on the 1st, Harare time.
- A recipient belongs to one customer. The database stops a customer sending to another customer's recipient.
- The fee is rounded to the nearest cent, with half a cent rounding up.

## Not finished yet

- The transfer endpoints. Only `/health` exists so far.
