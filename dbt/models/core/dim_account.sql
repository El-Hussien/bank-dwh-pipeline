-- One row per account, with its home district, statement frequency and owner.
with account as (
    select
        account_id::int   as account_id,
        district_id::int  as district_id,
        frequency         as frequency_code,
        {{ yymmdd_to_date('date') }} as opened_date
    from {{ source('staging', 'berka_account') }}
),
owner as (
    select account_id::int as account_id, client_id::int as owner_client_id
    from {{ source('staging', 'berka_disp') }}
    where type = 'OWNER'
)
select
    a.account_id,
    a.district_id,
    f.frequency        as statement_frequency,
    a.opened_date,
    o.owner_client_id
from account a
left join {{ ref('ref_account_frequency') }} f on f.frequency_code = a.frequency_code
left join owner o on o.account_id = a.account_id
