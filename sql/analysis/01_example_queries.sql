-- Example questions answered from the mart layer. Run in DBeaver (or psql).

-- 1. Which regions have the riskiest loan books?
SELECT region,
       count(*)                                              AS loans,
       round(sum(loan_amount))                               AS total_lent,
       round(100.0 * avg(is_problematic::int), 1)            AS pct_problematic
FROM mart.mart_loan_portfolio
GROUP BY region
ORDER BY pct_problematic DESC;

-- 2. Bank-wide monthly cash flow trend
SELECT month_start,
       sum(total_credits) AS credits,
       sum(total_debits)  AS debits,
       sum(net_cash_flow) AS net_flow
FROM mart.mart_account_monthly
GROUP BY month_start
ORDER BY month_start;

-- 3. How often do accounts go overdrawn, by region?
SELECT region,
       count(*)                                          AS account_months,
       round(100.0 * avg(had_overdraft::int), 1)         AS pct_months_overdrawn
FROM mart.mart_account_monthly
GROUP BY region
ORDER BY pct_months_overdrawn DESC;

-- 4. Do borrowers differ by gender and age band?
SELECT owner_gender,
       width_bucket(owner_age_at_loan, 20, 80, 6)        AS age_band_of_10y,
       count(*)                                          AS loans,
       round(avg(loan_amount))                           AS avg_loan,
       round(100.0 * avg(is_problematic::int), 1)        AS pct_problematic
FROM mart.mart_loan_portfolio
GROUP BY owner_gender, age_band_of_10y
ORDER BY owner_gender, age_band_of_10y;

-- 5. Ten most active accounts by lifetime credits
SELECT account_id, region, n_transactions, total_credits, n_loans, n_cards
FROM mart.mart_account_summary
ORDER BY total_credits DESC
LIMIT 10;
