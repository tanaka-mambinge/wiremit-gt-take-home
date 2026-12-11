# Wiremit transfers service

Customers send money in USD to recipients they have saved.

## Contents

- [Where I focused and why](#where-i-focused-and-why)
- [Folders](#folders)
- [Start the service](#start-the-service)
- [Endpoints](#endpoints)
- [Run the three queries](#run-the-three-queries)
- [Run the tests](#run-the-tests)
- [Assumptions](#assumptions)
- [What I would do next](#what-i-would-do-next)

## Where I focused and why

I focused on the backend: the database, the fee calculation and the API. This service moves money, so
being correct matters more than having many features.

- **The database protects itself.** It rejects a transfer to another customer's saved person, an amount
  outside the limits, an unknown status, and a total that isn't the amount plus the fee. A bug in the
  code can't save any of these.
- **Money is never a float.** It is `NUMERIC` in the database, `Decimal` in Python and text in responses.
- **Cancelling is one statement** that only changes a `PENDING` transfer, so two requests at the same
  time can't both succeed.
- **Every rejected request says what is wrong,** field by field, and the tests cover those cases.

I also built a [Flutter app](mobile/README.md) to show the API being used. The brief doesn't require it.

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

I added some endpoints the brief doesn't ask for. The mobile app uses `GET /customers`,
`GET /customers/{id}/recipients`, `GET /transfer-limits` and `POST /transfers/quote`, which shows the
fee without saving anything. `POST /customers/{id}/recipients` and
`PATCH /customers/{id}/recipients/{recipientId}` add and edit saved people.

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

- A transfer changes status once, and `status_changed_at` records when.
- Monthly totals count `PENDING` and `PAID` transfers. Cancelled and failed transfers sent no money.
- A month starts at midnight on the 1st, Harare time.
- A recipient belongs to one customer. The database stops a customer sending to another customer's recipient.
- The fee is rounded to the nearest cent, with half a cent rounding up.
- A customer can't send money to their own phone number.
- Money is returned as text, such as `"103.00"`, so that no program rounds it as a float.
- There is no sign-in, as the brief doesn't ask for one.

## What I would do next

1. **Add sign-in.** Today anyone who can reach the API can act as any customer.
2. **Stop duplicate transfers.** If a reply is lost and the request is sent again, two transfers are
   saved. The sender would give each transfer a unique key and the API would save it once.
3. **Pay transfers out.** Nothing moves a transfer from `PENDING` to `PAID` or `FAILED` yet.
4. **Check phone numbers properly.** The own-number check compares digits, so `077...` and `+263 77...`
   count as different numbers.
5. **Show the list a page at a time,** with a date filter, once customers have many transfers.
6. **Use database migrations,** so the tables can change without starting again.
