-- Reconciliation: loaded row counts vs. the published Berka row counts.
WITH expected(table_name, expected_rows) AS (
    VALUES ('berka_account',     4500),
           ('berka_card',         892),
           ('berka_client',      5369),
           ('berka_disp',        5369),
           ('berka_district',      77),
           ('berka_loan',         682),
           ('berka_order',       6471),
           ('berka_trans',    1056320)
),
actual(table_name, actual_rows) AS (
    SELECT 'berka_account',  count(*) FROM staging.berka_account  UNION ALL
    SELECT 'berka_card',     count(*) FROM staging.berka_card     UNION ALL
    SELECT 'berka_client',   count(*) FROM staging.berka_client   UNION ALL
    SELECT 'berka_disp',     count(*) FROM staging.berka_disp     UNION ALL
    SELECT 'berka_district', count(*) FROM staging.berka_district UNION ALL
    SELECT 'berka_loan',     count(*) FROM staging.berka_loan     UNION ALL
    SELECT 'berka_order',    count(*) FROM staging.berka_order    UNION ALL
    SELECT 'berka_trans',    count(*) FROM staging.berka_trans
)
SELECT e.table_name,
       e.expected_rows,
       a.actual_rows,
       CASE WHEN e.expected_rows = a.actual_rows THEN 'OK' ELSE 'MISMATCH' END AS status
FROM expected e
JOIN actual a USING (table_name)
ORDER BY e.table_name;
