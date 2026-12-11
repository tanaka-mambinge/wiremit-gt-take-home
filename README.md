# Wiremit transfers service

This is my take on the transfers service: customers send money in USD to people they've saved.

## Contents

- [Where I put my effort](#where-i-put-my-effort)
- [Running the service](#running-the-service)
- [Running the tests](#running-the-tests)
- [Running the app](#running-the-app)
- [The endpoints](#the-endpoints)
- [Assumptions I made](#assumptions-i-made)
- [What I'd do next](#what-id-do-next)
- [The app in use](#the-app-in-use)

## Where I put my effort

Mostly the backend. It moves money, so I'd rather it did a few things correctly than a lot of things loosely.

- The database doesn't just trust my code. It refuses a transfer to someone saved under another customer, an
  amount outside the limits, an unknown status, or a total that isn't the amount plus the fee.
- Money is never a float: `NUMERIC` in the database, `Decimal` in Python, text in responses.
- Cancelling is a single update that only touches a `PENDING` transfer, so two requests arriving together
  can't both succeed.
- A rejected request says which field is wrong and why.

The code is in `api/` (routes, input checks and services are kept apart), the SQL is in `db/`, and my reasoning
is in [docs/research.md](docs/research.md). The Flutter app in `mobile/` is an extra.

## Running the service

You'll need Docker with Docker Compose. I wrote the commands on Linux; on Windows, use WSL or Git Bash.

```bash
cp .env.example .env
```

```bash
docker compose up --build
```

That starts PostgreSQL with the schema and sample data, then the API. Check http://localhost:8000/health, or try
the endpoints at http://localhost:8000/docs.

To run the three queries:

```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < db/queries.sql
```

To start again with an empty database and fresh sample dates, run this and then start it as above:

```bash
docker compose down -v
```

## Running the tests

You'll need [uv](https://docs.astral.sh/uv/) and the database running. The tests undo whatever they write.

```bash
docker compose up -d --wait db
```

```bash
uv run --directory api --env-file ../.env python -m unittest discover -v
```

They also run on GitHub Actions on every push.

## Running the app

You'll need [Flutter](https://docs.flutter.dev/get-started/install) 3.44 or newer, the Android SDK, JDK 17 or
newer, and an emulator or an Android phone with USB debugging on. Start the service first.

The only setting is `API_URL`, the address of the service. It defaults to `http://10.0.2.2:8000`, which is your
computer as seen from an emulator. The app has no `.env` file and no keys.

On an emulator:

```bash
cd mobile
```

```bash
flutter run
```

On your own phone, plugged in by cable:

```bash
adb reverse tcp:8000 tcp:8000
```

```bash
flutter run --dart-define=API_URL=http://127.0.0.1:8000
```

A release build only talks to `https`:

```bash
flutter build apk --release --dart-define=API_URL=https://your-service.example.com
```

The app's own tests:

```bash
flutter test
```

## The endpoints

| Request | What it does | Errors |
| --- | --- | --- |
| `GET /health` | Checks the service and its database | `503` |
| `POST /transfers` | Creates a `PENDING` transfer, returns `201` | `400` |
| `GET /transfers/{id}` | Shows one transfer | `404` |
| `PATCH /transfers/{id}/cancel` | Cancels a pending transfer | `404`, `409` |
| `GET /customers/{id}/transfers` | Lists newest first, optionally `?status=PAID` | `400`, `404` |

The app needed a few you didn't ask for: listing customers and saved people, the transfer limits, a fee quote that
saves nothing, and adding or editing saved people. They're all on the `/docs` page.

```bash
curl -X POST http://localhost:8000/transfers -H 'Content-Type: application/json' -d '{"customerId": 1, "recipientId": 1, "amount": "100.00"}'
```

## Assumptions I made

- A transfer changes status once, from pending to paid, failed or cancelled. `status_changed_at` records when.
- Monthly totals count `PENDING` and `PAID` transfers, since the others didn't send anything.
- A month starts at midnight on the 1st, Harare time.
- Each saved person belongs to one customer.
- The fee is rounded to the nearest cent, with half a cent going up.
- You can't send money to your own phone number.
- There's no sign-in, because the brief didn't ask for one.

## What I'd do next

1. Add sign-in. Right now anyone who can reach the API can act as any customer.
2. Stop duplicate transfers, with a unique key on each request so a retry isn't saved twice.
3. Handle payouts. Nothing moves a transfer to `PAID` or `FAILED` yet.
4. Check phone numbers properly: `077...` and `+263 77...` look different to my own-number check.
5. Page the transfer list and add a date filter.
6. Add database migrations.

## The app in use

<img src="docs/app-demo.webp" alt="Sending money in the app, cancelling the transfer and filtering the list" width="300">
