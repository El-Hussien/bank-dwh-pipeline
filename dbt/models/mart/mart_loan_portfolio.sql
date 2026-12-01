-- Grain: one row per loan, enriched with borrower and region (loan portfolio view).
-- interest_cost = everything repaid beyond the principal (monthly payment x duration - amount).
select
    l.loan_id,
    l.account_id,
    a.owner_client_id,
    c.gender                                                   as owner_gender,
    date_part('year', age(l.loan_date, c.birth_date))::int     as owner_age_at_loan,
    d.district_name,
    d.region,
    l.loan_date,
    l.loan_amount,
    l.duration_months,
    l.monthly_payment,
    l.total_repayment,
    (l.total_repayment - l.loan_amount)                        as interest_cost,
    round(100.0 * (l.total_repayment - l.loan_amount) / nullif(l.loan_amount, 0), 1) as interest_cost_pct,
    l.loan_status,
    l.is_finished,
    l.is_problematic
from {{ ref('fct_loan') }} l
left join {{ ref('dim_account') }}  a on a.account_id  = l.account_id
left join {{ ref('dim_client') }}   c on c.client_id   = a.owner_client_id
left join {{ ref('dim_district') }} d on d.district_id = a.district_id
