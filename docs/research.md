# Research and decisions

Notes on what I looked up and why the service is built this way.

## Backend: FastAPI and PostgreSQL

Backend is where I'm focusing. PostgreSQL gives exact money types and constraints, so the database
rejects bad data even if the code has a bug.

## Layers

`routes/` take the request, `schemas/` check it, `services/` do the work and `models.py` maps the tables.
Each check or rule has one obvious place to live.

## Validation: Marshmallow

FastAPI already ships with Pydantic, so Pydantic was the smaller choice. I went with Marshmallow
because I like its flow: load the input, catch one `ValidationError`, return messages grouped by field.

The catch: FastAPI checks some things first and answers `422`. The request class therefore accepts
anything, and a handler in `main.py` turns the remaining `422` cases into `400`.

## Database access: SQLAlchemy ORM

The tables are created by `db/schema.sql` and the three queries are plain SQL in `db/queries.sql`.
The API uses the SQLAlchemy ORM, which sends values separately from the query, so input is never run
as SQL. I skipped SQLModel (another layer on top of SQLAlchemy) and migrations (one fixed schema).

## Settings

- `Settings` (Pydantic): values that differ per machine, such as the database address, read from
  environment variables. This is what [FastAPI's docs](https://fastapi.tiangolo.com/advanced/settings/)
  suggest.
- `TransferRules` (read-only dataclass): the limits and fee. They're the same everywhere, so by the
  [Twelve-Factor](https://12factor.net/config) idea they belong in code, not in the environment.

Larger payment platforms keep such rules as data that can differ per account
([Adyen transfer limits](https://docs.adyen.com/business-accounts/use-transfer-limits),
[Stripe pricing schemes](https://docs.stripe.com/connect/platform-pricing-tools/pricing-schemes)).
That's more than this version needs.

## Money

`Decimal` in Python and `NUMERIC(12,2)` in PostgreSQL, never floats. The fee is rounded to the cent
with half a cent going up. Responses send money as text, such as `"103.00"`.

## Cancelling

Cancel is a single `UPDATE ... WHERE status = 'PENDING'`. Reading the status first and updating
afterwards would let two requests both succeed.

## IDs

IDs are currently `BIGINT` numbers: simple and easy to type. The weakness is that they can be guessed
and they show how many records exist.

- [Stripe](https://dev.to/stripe/designing-apis-for-humans-object-ids-3o5a) uses a type prefix plus
  random text.
- [Wise](https://docs.wise.com/api-reference/standard-transfer/transfercreate) uses a number for the transfer,
  plus a UUID sent by the caller so a retry doesn't send money twice.
- UUIDv7 is time-ordered and
  [easier on large indexes](https://www.credativ.de/en/blog/postgresql-en/a-deeper-look-at-old-uuidv4-vs-new-uuidv7-in-postgresql-18/)
  than random UUIDv4. It is built into PostgreSQL 18; this project uses 17.

A hard-to-guess ID would help, but it doesn't replace sign-in and ownership checks.

## Ideas for later

- Sign-in, so customers only see their own transfers.
- A retry key on `POST /transfers`, like Wise's, to stop double sends.
- Public IDs that can't be guessed.
- Limits and fees stored in the database.
