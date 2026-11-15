-- Data profiling of the Berka staging tables. Read-only: changes nothing.
-- Output: one result set (section, item, n). Everything is TEXT in staging,
-- so every check is regex-guarded and cannot fail on dirty values.

CREATE OR REPLACE FUNCTION pg_temp.lbl(v text) RETURNS text
LANGUAGE sql IMMUTABLE AS
$$ SELECT CASE WHEN v IS NULL THEN '<NULL>' WHEN v = '' THEN '<empty>' ELSE v END $$;

SELECT section, item, n
FROM (

  -- 1. Keys: rows with a NULL or duplicate key (expected 0 everywhere)
  SELECT 'pk_problems' AS section, 'account.account_id' AS item, count(*) - count(DISTINCT account_id) AS n FROM staging.berka_account
  UNION ALL SELECT 'pk_problems', 'client.client_id',  count(*) - count(DISTINCT client_id)  FROM staging.berka_client
  UNION ALL SELECT 'pk_problems', 'disp.disp_id',      count(*) - count(DISTINCT disp_id)    FROM staging.berka_disp
  UNION ALL SELECT 'pk_problems', 'card.card_id',      count(*) - count(DISTINCT card_id)    FROM staging.berka_card
  UNION ALL SELECT 'pk_problems', 'loan.loan_id',      count(*) - count(DISTINCT loan_id)    FROM staging.berka_loan
  UNION ALL SELECT 'pk_problems', 'order.order_id',    count(*) - count(DISTINCT order_id)   FROM staging.berka_order
  UNION ALL SELECT 'pk_problems', 'trans.trans_id',    count(*) - count(DISTINCT trans_id)   FROM staging.berka_trans
  UNION ALL SELECT 'pk_problems', 'district.a1',       count(*) - count(DISTINCT a1)         FROM staging.berka_district

  -- 2. Orphans: child rows whose parent does not exist (expected 0)
  UNION ALL SELECT 'orphans', 'account.district_id -> district', count(*) FROM staging.berka_account x
    WHERE NOT EXISTS (SELECT 1 FROM staging.berka_district p WHERE p.a1 = x.district_id)
  UNION ALL SELECT 'orphans', 'client.district_id -> district', count(*) FROM staging.berka_client x
    WHERE NOT EXISTS (SELECT 1 FROM staging.berka_district p WHERE p.a1 = x.district_id)
  UNION ALL SELECT 'orphans', 'disp.client_id -> client', count(*) FROM staging.berka_disp x
    WHERE NOT EXISTS (SELECT 1 FROM staging.berka_client p WHERE p.client_id = x.client_id)
  UNION ALL SELECT 'orphans', 'disp.account_id -> account', count(*) FROM staging.berka_disp x
    WHERE NOT EXISTS (SELECT 1 FROM staging.berka_account p WHERE p.account_id = x.account_id)
  UNION ALL SELECT 'orphans', 'card.disp_id -> disp', count(*) FROM staging.berka_card x
    WHERE NOT EXISTS (SELECT 1 FROM staging.berka_disp p WHERE p.disp_id = x.disp_id)
  UNION ALL SELECT 'orphans', 'loan.account_id -> account', count(*) FROM staging.berka_loan x
    WHERE NOT EXISTS (SELECT 1 FROM staging.berka_account p WHERE p.account_id = x.account_id)
  UNION ALL SELECT 'orphans', 'order.account_id -> account', count(*) FROM staging.berka_order x
    WHERE NOT EXISTS (SELECT 1 FROM staging.berka_account p WHERE p.account_id = x.account_id)
  UNION ALL SELECT 'orphans', 'trans.account_id -> account', count(*) FROM staging.berka_trans x
    WHERE NOT EXISTS (SELECT 1 FROM staging.berka_account p WHERE p.account_id = x.account_id)

  -- 3. District columns holding NULL, empty or '?' placeholders (only problem columns are listed)
  UNION ALL SELECT 'district_placeholders', t.col, count(*)
    FROM staging.berka_district d
    CROSS JOIN LATERAL (VALUES
      ('a1',d.a1),('a2',d.a2),('a3',d.a3),('a4',d.a4),('a5',d.a5),('a6',d.a6),('a7',d.a7),('a8',d.a8),
      ('a9',d.a9),('a10',d.a10),('a11',d.a11),('a12',d.a12),('a13',d.a13),('a14',d.a14),('a15',d.a15),('a16',d.a16)
    ) AS t(col, val)
    WHERE t.val IS NULL OR t.val IN ('', '?')
    GROUP BY t.col

  -- 4. Code values in categorical columns (drives the decoding rules in core)
  UNION ALL SELECT 'domain: account.frequency', pg_temp.lbl(frequency),  count(*) FROM staging.berka_account GROUP BY frequency
  UNION ALL SELECT 'domain: disp.type',          pg_temp.lbl(type),       count(*) FROM staging.berka_disp    GROUP BY type
  UNION ALL SELECT 'domain: card.type',          pg_temp.lbl(type),       count(*) FROM staging.berka_card    GROUP BY type
  UNION ALL SELECT 'domain: loan.status',        pg_temp.lbl(status),     count(*) FROM staging.berka_loan    GROUP BY status
  UNION ALL SELECT 'domain: trans.type',         pg_temp.lbl(type),       count(*) FROM staging.berka_trans   GROUP BY type
  UNION ALL SELECT 'domain: trans.operation',    pg_temp.lbl(operation),  count(*) FROM staging.berka_trans   GROUP BY operation
  UNION ALL SELECT 'domain: trans.k_symbol',     pg_temp.lbl(k_symbol),   count(*) FROM staging.berka_trans   GROUP BY k_symbol
  UNION ALL SELECT 'domain: order.k_symbol',     pg_temp.lbl(k_symbol),   count(*) FROM staging.berka_order   GROUP BY k_symbol

  -- 5. Dates (YYMMDD): malformed count and min..max range
  UNION ALL SELECT 'dates', 'account.date malformed', count(*) FROM staging.berka_account WHERE date IS NULL OR date !~ '^[0-9]{6}$'
  UNION ALL SELECT 'dates', 'loan.date malformed',    count(*) FROM staging.berka_loan    WHERE date IS NULL OR date !~ '^[0-9]{6}$'
  UNION ALL SELECT 'dates', 'trans.date malformed',   count(*) FROM staging.berka_trans   WHERE date IS NULL OR date !~ '^[0-9]{6}$'
  UNION ALL SELECT 'dates', 'card.issued malformed',  count(*) FROM staging.berka_card    WHERE issued IS NULL OR issued !~ '^[0-9]{6} 00:00:00$'
  UNION ALL SELECT 'dates', 'account.date range ' || min(date) || ' .. ' || max(date), count(*) FROM staging.berka_account
  UNION ALL SELECT 'dates', 'loan.date range '    || min(date) || ' .. ' || max(date), count(*) FROM staging.berka_loan
  UNION ALL SELECT 'dates', 'trans.date range '   || min(date) || ' .. ' || max(date), count(*) FROM staging.berka_trans
  UNION ALL SELECT 'dates', 'card.issued range '  || min(left(issued,6)) || ' .. ' || max(left(issued,6)), count(*) FROM staging.berka_card

  -- 6. Numeric fields: values that are not plain numbers, and negatives
  UNION ALL SELECT 'numeric_invalid', 'trans.amount',  count(*) FROM staging.berka_trans WHERE amount  IS NULL OR amount  !~ '^-?[0-9]+(\.[0-9]+)?$'
  UNION ALL SELECT 'numeric_invalid', 'trans.balance', count(*) FROM staging.berka_trans WHERE balance IS NULL OR balance !~ '^-?[0-9]+(\.[0-9]+)?$'
  UNION ALL SELECT 'numeric_invalid', 'loan.amount',   count(*) FROM staging.berka_loan  WHERE amount  IS NULL OR amount  !~ '^-?[0-9]+(\.[0-9]+)?$'
  UNION ALL SELECT 'numeric_invalid', 'loan.duration', count(*) FROM staging.berka_loan  WHERE duration IS NULL OR duration !~ '^[0-9]+$'
  UNION ALL SELECT 'numeric_invalid', 'loan.payments', count(*) FROM staging.berka_loan  WHERE payments IS NULL OR payments !~ '^-?[0-9]+(\.[0-9]+)?$'
  UNION ALL SELECT 'numeric_invalid', 'order.amount',  count(*) FROM staging.berka_order WHERE amount  IS NULL OR amount  !~ '^-?[0-9]+(\.[0-9]+)?$'
  UNION ALL SELECT 'negatives', 'trans.amount < 0',  count(*) FROM staging.berka_trans WHERE amount  ~ '^-'
  UNION ALL SELECT 'negatives', 'trans.balance < 0', count(*) FROM staging.berka_trans WHERE balance ~ '^-'

  -- 7. Client birth numbers: gender is encoded in the month (women: month + 50)
  UNION ALL SELECT 'birth_number',
      CASE WHEN birth_number IS NULL OR birth_number !~ '^[0-9]{6}$' THEN 'malformed'
           WHEN substr(birth_number, 3, 2)::int BETWEEN 1  AND 12 THEN 'male (month 01-12)'
           WHEN substr(birth_number, 3, 2)::int BETWEEN 51 AND 62 THEN 'female (month 51-62)'
           ELSE 'invalid month' END,
      count(*)
    FROM staging.berka_client GROUP BY 2
  UNION ALL SELECT 'birth_number', 'birth year (YY) range ' || min(left(birth_number,2)) || ' .. ' || max(left(birth_number,2)), count(*)
    FROM staging.berka_client WHERE birth_number ~ '^[0-9]{6}$'

) r
ORDER BY section, n DESC, item;
