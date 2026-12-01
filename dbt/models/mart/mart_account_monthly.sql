-- Grain: one row per account per calendar month IN WHICH THE ACCOUNT HAD ACTIVITY
-- (sparse by design: months without transactions have no row).
-- Only order-independent measures are used: sums, counts and min. The source has
-- several transactions per day with no reliable intra-day order, so a "closing
-- balance" would be a guess and is deliberately not offered.
with tx as (
    select
        account_id,
        date_trunc('month', transaction_date)::date as month_start,
        direction, amount, signed_amount, balance_after, category
    from {{ ref('fct_transaction') }}
),
agg as (
    select
        account_id,
        month_start,
        count(*)                                                      as n_transactions,
        count(*) filter (where direction = 'CREDIT')                  as n_credits,
        count(*) filter (where direction = 'DEBIT')                   as n_debits,
        coalesce(sum(amount) filter (where direction = 'CREDIT'), 0)  as total_credits,
        coalesce(sum(amount) filter (where direction = 'DEBIT'), 0)   as total_debits,
        sum(signed_amount)                                            as net_cash_flow,
        min(balance_after)                                            as lowest_balance,
        coalesce(sum(amount) filter (where category = 'INTEREST_CREDITED'), 0) as interest_credited,
        coalesce(sum(amount) filter (where category in ('STATEMENT_FEE', 'PENALTY_INTEREST')), 0) as fees_and_penalties
    from tx
    group by account_id, month_start
)
select
    a.account_id::text || '-' || to_char(a.month_start, 'YYYYMM') as account_month_key,
    a.account_id,
    a.month_start,
    d.district_name,
    d.region,
    a.n_transactions,
    a.n_credits,
    a.n_debits,
    a.total_credits,
    a.total_debits,
    a.net_cash_flow,
    a.lowest_balance,
    (a.lowest_balance < 0) as had_overdraft,
    a.interest_credited,
    a.fees_and_penalties
from agg a
left join {{ ref('dim_account') }}  acc on acc.account_id  = a.account_id
left join {{ ref('dim_district') }} d   on d.district_id    = acc.district_id
