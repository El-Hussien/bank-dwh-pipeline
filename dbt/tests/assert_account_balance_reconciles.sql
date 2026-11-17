{{ config(severity='warn') }}
-- End-to-end check of the credit/debit logic: starting from zero, the sum of
-- signed amounts for an account must equal its final balance. The final balance
-- is the balance reported on a transaction made on the account's last day.
-- Returns accounts that do NOT reconcile. Severity is "warn" because this is a
-- business-data sanity check, not a pipeline failure.
with totals as (
    select account_id,
           sum(signed_amount)    as expected_final_balance,
           max(transaction_date) as last_date
    from {{ ref('fct_transaction') }}
    group by account_id
)
select t.account_id, t.expected_final_balance
from totals t
where not exists (
    select 1
    from {{ ref('fct_transaction') }} f
    where f.account_id       = t.account_id
      and f.transaction_date = t.last_date
      and f.balance_after    = t.expected_final_balance
)
