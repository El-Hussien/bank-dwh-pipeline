-- For each (type, operation) combination, test empirically whether the balance goes
-- UP or DOWN by the amount, using only "clean" rows: the transaction is the only
-- one on its day for that account AND so is the previous one, so ordering is certain.
-- Read-only. Output: one row per combination.
WITH t AS (
    SELECT account_id,
           date,
           trans_id::bigint                         AS trans_id,
           type,
           COALESCE(NULLIF(btrim(operation), ''), '<none>') AS operation,
           amount::numeric                          AS amount,
           balance::numeric                         AS balance,
           count(*) OVER (PARTITION BY account_id, date) AS n_same_day
    FROM staging.berka_trans
),
l AS (
    SELECT *,
           lag(balance)    OVER w AS prev_balance,
           lag(n_same_day) OVER w AS prev_n_same_day
    FROM t
    WINDOW w AS (PARTITION BY account_id ORDER BY date, trans_id)
)
SELECT type,
       operation,
       count(*)                                                         AS rows_checked,
       count(*) FILTER (WHERE balance - prev_balance =  amount)         AS balance_rose,
       count(*) FILTER (WHERE balance - prev_balance = -amount)         AS balance_fell,
       count(*) FILTER (WHERE balance - prev_balance NOT IN (amount, -amount)) AS neither
FROM l
WHERE n_same_day = 1 AND prev_n_same_day = 1 AND prev_balance IS NOT NULL
GROUP BY type, operation
ORDER BY type, operation;
