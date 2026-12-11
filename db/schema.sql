-- amounts are USD

CREATE TABLE customers (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name  TEXT        NOT NULL CHECK (btrim(full_name) <> ''),
    phone      TEXT        NOT NULL UNIQUE CHECK (btrim(phone) <> ''),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE recipients (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id BIGINT      NOT NULL REFERENCES customers (id),
    full_name   TEXT        NOT NULL CHECK (btrim(full_name) <> ''),
    phone       TEXT        NOT NULL CHECK (btrim(phone) <> ''),
    pinned      BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- needed for the foreign key on transfers
    UNIQUE (customer_id, id)
);

CREATE TABLE transfers (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id  BIGINT         NOT NULL REFERENCES customers (id),
    recipient_id BIGINT         NOT NULL,
    amount       NUMERIC(12, 2) NOT NULL CHECK (amount BETWEEN 10 AND 1000),
    fee          NUMERIC(12, 2) NOT NULL CHECK (fee >= 2),
    total        NUMERIC(12, 2) NOT NULL CHECK (total = amount + fee),
    status       TEXT           NOT NULL DEFAULT 'PENDING'
                                CHECK (status IN ('PENDING', 'PAID', 'FAILED', 'CANCELLED')),
    created_at   TIMESTAMPTZ    NOT NULL DEFAULT now(),
    status_changed_at TIMESTAMPTZ,
    CHECK (fee = GREATEST(2.00, round(amount * 0.03, 2))),
    CHECK ((status = 'PENDING') = (status_changed_at IS NULL)),
    CHECK (status_changed_at >= created_at),
    -- can only send to your own recipients
    FOREIGN KEY (customer_id, recipient_id) REFERENCES recipients (customer_id, id)
);

CREATE INDEX transfers_customer_newest ON transfers (customer_id, created_at DESC);

CREATE INDEX transfers_pending_age ON transfers (created_at) WHERE status = 'PENDING';
