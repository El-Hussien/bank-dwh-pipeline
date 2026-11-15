-- Staging layer: Berka source data exactly as delivered.
-- Every business column is TEXT on purpose: staging never rejects or reinterprets
-- data. Typing, cleaning and decoding happen in the core layer.
-- Two metadata columns record lineage for every row.

CREATE SCHEMA IF NOT EXISTS staging;

DROP TABLE IF EXISTS staging.berka_account;
CREATE TABLE staging.berka_account (
    account_id   TEXT,
    district_id  TEXT,
    frequency    TEXT,
    date         TEXT,   -- YYMMDD
    _source_file TEXT        NOT NULL DEFAULT 'account.asc',
    _loaded_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

DROP TABLE IF EXISTS staging.berka_card;
CREATE TABLE staging.berka_card (
    card_id      TEXT,
    disp_id      TEXT,
    type         TEXT,
    issued       TEXT,   -- 'YYMMDD 00:00:00'
    _source_file TEXT        NOT NULL DEFAULT 'card.asc',
    _loaded_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

DROP TABLE IF EXISTS staging.berka_client;
CREATE TABLE staging.berka_client (
    client_id    TEXT,
    birth_number TEXT,   -- YYMMDD (men) or YYMM+50DD (women)
    district_id  TEXT,
    _source_file TEXT        NOT NULL DEFAULT 'client.asc',
    _loaded_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

DROP TABLE IF EXISTS staging.berka_disp;
CREATE TABLE staging.berka_disp (
    disp_id      TEXT,
    client_id    TEXT,
    account_id   TEXT,
    type         TEXT,   -- OWNER / DISPONENT
    _source_file TEXT        NOT NULL DEFAULT 'disp.asc',
    _loaded_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- District columns keep the anonymized source names (a1..a16).
-- They are given meaningful names in the core layer.
DROP TABLE IF EXISTS staging.berka_district;
CREATE TABLE staging.berka_district (
    a1  TEXT, a2  TEXT, a3  TEXT, a4  TEXT,
    a5  TEXT, a6  TEXT, a7  TEXT, a8  TEXT,
    a9  TEXT, a10 TEXT, a11 TEXT, a12 TEXT,
    a13 TEXT, a14 TEXT, a15 TEXT, a16 TEXT,
    _source_file TEXT        NOT NULL DEFAULT 'district.asc',
    _loaded_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

DROP TABLE IF EXISTS staging.berka_loan;
CREATE TABLE staging.berka_loan (
    loan_id      TEXT,
    account_id   TEXT,
    date         TEXT,   -- YYMMDD
    amount       TEXT,
    duration     TEXT,
    payments     TEXT,
    status       TEXT,   -- A / B / C / D
    _source_file TEXT        NOT NULL DEFAULT 'loan.asc',
    _loaded_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

DROP TABLE IF EXISTS staging.berka_order;
CREATE TABLE staging.berka_order (
    order_id     TEXT,
    account_id   TEXT,
    bank_to      TEXT,
    account_to   TEXT,
    amount       TEXT,
    k_symbol     TEXT,
    _source_file TEXT        NOT NULL DEFAULT 'order.asc',
    _loaded_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

DROP TABLE IF EXISTS staging.berka_trans;
CREATE TABLE staging.berka_trans (
    trans_id     TEXT,
    account_id   TEXT,
    date         TEXT,   -- YYMMDD
    type         TEXT,   -- PRIJEM / VYDAJ
    operation    TEXT,
    amount       TEXT,
    balance      TEXT,
    k_symbol     TEXT,
    bank         TEXT,
    account      TEXT,
    _source_file TEXT        NOT NULL DEFAULT 'trans.asc',
    _loaded_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
