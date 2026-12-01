-- Grain: one row per account, lifetime view (account 360).
with tx as (
    select
        account_id,
        count(*)                                                      as n_transactions,
        coalesce(sum(amount) filter (where direction = 'CREDIT'), 0)  as total_credits,
        coalesce(sum(amount) filter (where direction = 'DEBIT'), 0)   as total_debits,
        min(transaction_date)                                         as first_transaction_date,
        max(transaction_date)                                         as last_transaction_date,
        min(balance_after)                                            as lowest_balance,
        count(*) filter (where balance_after < 0)                     as n_overdrawn_transactions,
        count(distinct date_trunc('month', transaction_date))         as active_months
    from {{ ref('fct_transaction') }}
    group by account_id
),
cards as (
    select account_id, count(*) as n_cards from {{ ref('dim_card') }} group by account_id
),
loans as (
    select account_id, count(*) as n_loans, sum(loan_amount) as total_loan_amount
    from {{ ref('fct_loan') }} group by account_id
)
select
    a.account_id,
    a.opened_date,
    a.statement_frequency,
    d.district_name,
    d.region,
    a.owner_client_id,
    c.gender      as owner_gender,
    c.birth_date  as owner_birth_date,
    coalesce(t.n_transactions, 0)           as n_transactions,
    coalesce(t.total_credits, 0)            as total_credits,
    coalesce(t.total_debits, 0)             as total_debits,
    t.first_transaction_date,
    t.last_transaction_date,
    t.lowest_balance,
    coalesce(t.n_overdrawn_transactions, 0) as n_overdrawn_transactions,
    coalesce(t.active_months, 0)            as active_months,
    coalesce(cards.n_cards, 0)              as n_cards,
    coalesce(loans.n_loans, 0)              as n_loans,
    coalesce(loans.total_loan_amount, 0)    as total_loan_amount
from {{ ref('dim_account') }} a
left join {{ ref('dim_district') }} d on d.district_id = a.district_id
left join {{ ref('dim_client') }}   c on c.client_id   = a.owner_client_id
left join tx t                        on t.account_id  = a.account_id
left join cards                       on cards.account_id = a.account_id
left join loans                       on loans.account_id = a.account_id
