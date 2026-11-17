-- Birth number is YYMMDD; for women 50 is added to the month, so the month field
-- carries both birth month and gender. Decoded here once, for everyone downstream.
with src as (
    select
        client_id::int   as client_id,
        district_id::int as district_id,
        case when birth_number ~ '^[0-9]{6}$' then substr(birth_number, 1, 2)::int end as yy,
        case when birth_number ~ '^[0-9]{6}$' then substr(birth_number, 3, 2)::int end as mm_raw,
        case when birth_number ~ '^[0-9]{6}$' then substr(birth_number, 5, 2)::int end as dd
    from {{ source('staging', 'berka_client') }}
),
decoded as (
    select
        client_id, district_id, yy, dd,
        case when mm_raw > 50 then 'F' when mm_raw is not null then 'M' end as gender,
        case when mm_raw > 50 then mm_raw - 50 else mm_raw end             as mm
    from src
)
select
    client_id,
    district_id,
    gender,
    {{ safe_date('1900 + yy', 'mm', 'dd') }} as birth_date
from decoded
