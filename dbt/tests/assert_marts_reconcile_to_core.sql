-- Every mart must add up to the core layer. Returns the checks that do NOT match
-- (a passing test returns nothing). Catches dropped rows, duplicated joins and
-- aggregation mistakes in the marts.
with checks as (
    select 'monthly: transactions' as check_name,
           (select sum(n_transactions) from {{ ref('mart_account_monthly') }})::numeric as mart_value,
           (select count(*) from {{ ref('fct_transaction') }})::numeric                 as core_value
    union all
    select 'monthly: net cash flow',
           (select sum(net_cash_flow) from {{ ref('mart_account_monthly') }}),
           (select sum(signed_amount) from {{ ref('fct_transaction') }})
    union all
    select 'monthly: total credits',
           (select sum(total_credits) from {{ ref('mart_account_monthly') }}),
           (select sum(amount) from {{ ref('fct_transaction') }} where direction = 'CREDIT')
    union all
    select 'monthly: total debits',
           (select sum(total_debits) from {{ ref('mart_account_monthly') }}),
           (select sum(amount) from {{ ref('fct_transaction') }} where direction = 'DEBIT')
    union all
    select 'summary: accounts',
           (select count(*) from {{ ref('mart_account_summary') }}),
           (select count(*) from {{ ref('dim_account') }})
    union all
    select 'summary: transactions',
           (select sum(n_transactions) from {{ ref('mart_account_summary') }}),
           (select count(*) from {{ ref('fct_transaction') }})
    union all
    select 'summary: loan amount',
           (select sum(total_loan_amount) from {{ ref('mart_account_summary') }}),
           (select sum(loan_amount) from {{ ref('fct_loan') }})
    union all
    select 'loans: rows',
           (select count(*) from {{ ref('mart_loan_portfolio') }}),
           (select count(*) from {{ ref('fct_loan') }})
    union all
    select 'loans: amount',
           (select sum(loan_amount) from {{ ref('mart_loan_portfolio') }}),
           (select sum(loan_amount) from {{ ref('fct_loan') }})
)
select * from checks where mart_value is distinct from core_value
