-- Grain: one row per loan.
with loan as (
    select
        loan_id::int                  as loan_id,
        account_id::int               as account_id,
        {{ yymmdd_to_date('date') }}  as loan_date,
        amount::numeric(14,2)         as loan_amount,
        duration::int                 as duration_months,
        payments::numeric(14,2)       as monthly_payment,
        status                        as status_code
    from {{ source('staging', 'berka_loan') }}
)
select
    l.loan_id,
    l.account_id,
    to_char(l.loan_date, 'YYYYMMDD')::int          as loan_date_key,
    l.loan_date,
    l.loan_amount,
    l.duration_months,
    l.monthly_payment,
    (l.monthly_payment * l.duration_months)::numeric(14,2) as total_repayment,
    s.status         as loan_status,
    s.is_finished,
    s.is_problematic
from loan l
left join {{ ref('ref_loan_status') }} s on s.status_code = l.status_code
