# Wiremit transfers service

This is my take on the transfers service: customers send money in USD to people they've saved.

## Contents

- [Where I put my effort](#where-i-put-my-effort)
- [How it's laid out](#how-its-laid-out)
- [Getting it running](#getting-it-running)
- [The endpoints](#the-endpoints)
- [The three queries](#the-three-queries)
- [Running the tests](#running-the-tests)
- [Assumptions I made](#assumptions-i-made)
- [What I'd do next](#what-id-do-next)

## Where I put my effort

Mostly the backend: the database, the fee calculation and the API. It's a service that moves money, so I'd
rather it did a few things correctly than a lot of things loosely.

The things I cared about most:

- The database doesn't just trust my code. Even if I had a bug, it would still refuse a transfer to someone
  saved under another customer, an amount outside the limits, a status that doesn't exist, or a total that
  isn't the amount plus the fee.
- Money is never a float. It's `NUMERIC` in the database, `Decimal` in Python and text in responses.
- Cancelling is a single update that only touches a `PENDING` transfer, so two requests arriving together
  can't both succeed.
- When a request is rejected, the response says which field is wrong and why, and I've tested those cases.

I also built a small [Flutter app](mobile/README.md) on top of the API. You didn't ask for it, I just wanted
to see the service being used properly.

## How it's laid out

- `api/` is the FastAPI service, with its tests and Dockerfile. Inside `api/app/`:
  - `routes/` has the endpoints
  - `schemas/` checks the input
  - `services/` does the actual work, like calculating the fee and saving transfers
  - `models.py` describes the three tables
  - `config.py` holds the transfer limits and fee settings
  - `database.py` sets up the connection
- `db/` has `schema.sql`, `sample_data.sql` and `queries.sql`
- `mobile/` is the Flutter app
- `docs/` has [my research and the decisions I made](docs/research.md)

## Getting it running

You'll need Docker with Docker Compose. I wrote these commands on Linux and they should work the same on
macOS. If you're on Windows, use WSL or Git Bash.

```bash
cp .env.example .env
```

```bash
docker compose up --build
```

That starts PostgreSQL, loads the schema and sample data, then starts the API. You can check it's up at
http://localhost:8000/health, and try the endpoints out at http://localhost:8000/docs.

If you want a clean database with fresh sample dates, remove the old one and start again:

```bash
docker compose down -v
```

## The endpoints

| Request | What it does | Errors |
| --- | --- | --- |
| `GET /health` | Checks the service and its database | `503` |
| `POST /transfers` | Creates a `PENDING` transfer, returns `201` | `400` |
| `GET /transfers/{id}` | Shows one transfer | `404` |
| `PATCH /transfers/{id}/cancel` | Cancels a pending transfer | `404`, `409` |
| `GET /customers/{id}/transfers` | Lists newest first, optionally `?status=PAID` | `400`, `404` |

I added a few you didn't ask for. The app needed `GET /customers`, `GET /customers/{id}/recipients`,
`GET /transfer-limits` and `POST /transfers/quote` (which works out the fee without saving anything).
There's also `POST /customers/{id}/recipients` and `PATCH /customers/{id}/recipients/{recipientId}` for
adding and editing saved people.

Here's a transfer you can create:

```bash
curl -X POST http://localhost:8000/transfers -H 'Content-Type: application/json' -d '{"customerId": 1, "recipientId": 1, "amount": "100.00"}'
```

And if something's wrong with a request, you get told what:

```json
{"detail": {"amount": ["amount must be between 10.00 and 1000.00."]}}
```

## The three queries

With the service running:

```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < db/queries.sql
```

## Running the tests

You'll need [uv](https://docs.astral.sh/uv/) and the database running with the sample data. The tests undo
whatever they write, so your data stays as it was.

```bash
docker compose up -d db
```

```bash
uv run --directory api --env-file ../.env python -m unittest discover -v
```

They also run on GitHub Actions on every push.

## Assumptions I made

- A transfer only changes status once, from pending to paid, failed or cancelled. `status_changed_at`
  records when that happened.
- Monthly totals count `PENDING` and `PAID` transfers, since cancelled and failed ones didn't send anything.
- A month starts at midnight on the 1st, Harare time.
- Each saved person belongs to one customer.
- The fee is rounded to the nearest cent, with half a cent going up.
- You can't send money to your own phone number.
- Money comes back as text, like `"103.00"`, so nothing along the way rounds it as a float.
- There's no sign-in, because the brief didn't ask for one.

## What I'd do next

1. Add sign-in. Right now anyone who can reach the API can act as any customer, and that's the first thing
   I'd fix.
2. Stop duplicate transfers. If a response gets lost and the request is sent again, you end up with two. I'd
   have the sender include a unique key and only save it once.
3. Handle payouts. Nothing moves a transfer to `PAID` or `FAILED` yet.
4. Check phone numbers properly. My own-number check compares digits, so `077...` and `+263 77...` look like
   different numbers to it.
5. Page the transfer list and add a date filter, for when customers have a lot of transfers.
6. Add database migrations, so I can change the tables without starting over.
