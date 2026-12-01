{{ config(severity='warn') }}
-- Known source quirk: a small share of rows (about 1.3% on the full Berka data, mostly
-- interest credits) does not change the running balance by exactly the amount.
-- We keep the data as delivered and only warn if the anomaly rate climbs above 2%,
-- which would point to a load or decoding problem rather than the known quirk.
with t as (
    select account_id, transaction_date, transaction_id, signed_amount, balance_after,
           count(*) over (partition by account_id, transaction_date) as n_same_day
    from {{ ref('fct_transaction') }}
),
l as (
    select *,
           lag(balance_after) over w as prev_balance,
           lag(n_same_day)    over w as prev_n_same_day
    from t
    window w as (partition by account_id order by transaction_date, transaction_id)
),
clean as (
    select * from l
    where n_same_day = 1 and prev_n_same_day = 1 and prev_balance is not null
),
rate as (
    select count(*)                                                       as clean_rows,
           count(*) filter (where balance_after - prev_balance <> signed_amount) as anomalous_rows
    from clean
)
select clean_rows,
       anomalous_rows,
       round(100.0 * anomalous_rows / nullif(clean_rows, 0), 2) as anomaly_pct
from rate
where anomalous_rows > 0.02 * clean_rows
