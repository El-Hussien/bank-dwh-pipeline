-- Validates the credit/debit logic against the source's own running balance.
-- Uses only "clean" rows: the transaction is the only one on its day for the account
-- AND so is the previous one, so the order is certain. For such a row the balance must
-- never move AGAINST the direction (credit lowering it, or debit raising it).
-- Returns violating rows; a passing test returns nothing.
with t as (
    select account_id, transaction_date, transaction_id, direction, amount, balance_after,
           count(*) over (partition by account_id, transaction_date) as n_same_day
    from {{ ref('fct_transaction') }}
),
l as (
    select *,
           lag(balance_after) over w as prev_balance,
           lag(n_same_day)    over w as prev_n_same_day
    from t
    window w as (partition by account_id order by transaction_date, transaction_id)
)
select account_id, transaction_date, transaction_id, direction, amount, prev_balance, balance_after
from l
where n_same_day = 1
  and prev_n_same_day = 1
  and prev_balance is not null
  and amount <> 0
  and (   (direction = 'CREDIT' and balance_after - prev_balance = -amount)
       or (direction = 'DEBIT'  and balance_after - prev_balance =  amount))
