-- Full reload of the Berka staging tables from /data/raw/berka (all-or-nothing).
-- Source format: ';' delimited, header row, '"' quoting.
-- In CSV mode an unquoted empty field loads as NULL and a quoted "" as an empty
-- string, so the source's own distinction is preserved. Core handles both.

BEGIN;

TRUNCATE staging.berka_account, staging.berka_card, staging.berka_client,
         staging.berka_disp, staging.berka_district, staging.berka_loan,
         staging.berka_order, staging.berka_trans;

COPY staging.berka_account (account_id, district_id, frequency, date)
  FROM '/data/raw/berka/account.asc'
  WITH (FORMAT csv, DELIMITER ';', QUOTE '"', HEADER true);

COPY staging.berka_card (card_id, disp_id, type, issued)
  FROM '/data/raw/berka/card.asc'
  WITH (FORMAT csv, DELIMITER ';', QUOTE '"', HEADER true);

COPY staging.berka_client (client_id, birth_number, district_id)
  FROM '/data/raw/berka/client.asc'
  WITH (FORMAT csv, DELIMITER ';', QUOTE '"', HEADER true);

COPY staging.berka_disp (disp_id, client_id, account_id, type)
  FROM '/data/raw/berka/disp.asc'
  WITH (FORMAT csv, DELIMITER ';', QUOTE '"', HEADER true);

COPY staging.berka_district (a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15, a16)
  FROM '/data/raw/berka/district.asc'
  WITH (FORMAT csv, DELIMITER ';', QUOTE '"', HEADER true);

COPY staging.berka_loan (loan_id, account_id, date, amount, duration, payments, status)
  FROM '/data/raw/berka/loan.asc'
  WITH (FORMAT csv, DELIMITER ';', QUOTE '"', HEADER true);

COPY staging.berka_order (order_id, account_id, bank_to, account_to, amount, k_symbol)
  FROM '/data/raw/berka/order.asc'
  WITH (FORMAT csv, DELIMITER ';', QUOTE '"', HEADER true);

COPY staging.berka_trans (trans_id, account_id, date, type, operation, amount, balance, k_symbol, bank, account)
  FROM '/data/raw/berka/trans.asc'
  WITH (FORMAT csv, DELIMITER ';', QUOTE '"', HEADER true);

COMMIT;
