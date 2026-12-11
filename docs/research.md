# Research and decisions

Some notes on what I looked up and why I built things this way.

## FastAPI and PostgreSQL

I put my focus on the backend. I went with PostgreSQL because it has exact money types and good
constraints, so it can reject bad data even if my code gets something wrong.

## Layers

`routes/` take the request, `schemas/` check it, `services/` do the work and `models.py` maps the tables.
I like knowing exactly where a check or a rule lives.

## Validation with Marshmallow

FastAPI already comes with Pydantic, so using that would have been less to add. I went with Marshmallow
because I like how it flows: load the input, catch one `ValidationError`, send back messages grouped by
field.

The downside is that FastAPI checks some things before my code runs and answers with `422`. To get around
it, the request class accepts anything, and a handler in `main.py` turns the leftover `422` cases into `400`.

## SQLAlchemy ORM

The tables come from `db/schema.sql` and the three queries are plain SQL in `db/queries.sql`. The API uses
the SQLAlchemy ORM, which sends values separately from the query, so nothing a user types gets run as SQL.
I skipped SQLModel, which is another layer on top, and migrations, since there's only one schema so far.

## Settings

I split these in two:

- `Settings` (Pydantic) is for things that differ from machine to machine, like the database address. They
  come from environment variables, which is what
  [FastAPI's docs](https://fastapi.tiangolo.com/advanced/settings/) suggest.
- `TransferRules` (a read-only dataclass) holds the limits and the fee. Those are the same everywhere, so
  going by the [Twelve-Factor](https://12factor.net/config) idea they belong in code.

Bigger payment platforms store rules like these as data that can differ per account
([Adyen transfer limits](https://docs.adyen.com/business-accounts/use-transfer-limits),
[Stripe pricing schemes](https://docs.stripe.com/connect/platform-pricing-tools/pricing-schemes)).
That was more than I needed here.

## Money

`Decimal` in Python and `NUMERIC(12,2)` in PostgreSQL, never floats. The fee is rounded to the cent, with
half a cent going up, and responses send money as text like `"103.00"`.

## Cancelling

Cancelling is one `UPDATE ... WHERE status = 'PENDING'`. If I read the status first and updated afterwards,
something could change it in between and I'd overwrite it.

## IDs

I'm using plain `BIGINT` numbers because they're simple and easy to type. The catch is that they can be
guessed, and they show how many records there are. I looked at what others do:

- [Stripe](https://dev.to/stripe/designing-apis-for-humans-object-ids-3o5a) uses a type prefix plus random
  text.
- [Wise](https://docs.wise.com/api-reference/standard-transfer/transfercreate) uses a number for the
  transfer, plus a UUID from the caller so a retry doesn't send money twice.
- UUIDv7 is ordered by time and
  [kinder to large indexes](https://www.credativ.de/en/blog/postgresql-en/a-deeper-look-at-old-uuidv4-vs-new-uuidv7-in-postgresql-18/)
  than the random UUIDv4. It's built into PostgreSQL 18, and I'm on 17.

Harder-to-guess IDs would help, but they're no replacement for sign-in and ownership checks.

## Ideas for later

- Sign-in, so customers only see their own transfers.
- A retry key on `POST /transfers`, like Wise's, to stop double sends.
- Public IDs that can't be guessed.
- Limits and fees stored in the database.
