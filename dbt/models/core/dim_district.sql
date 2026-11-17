-- District demographics. Source columns A1..A16 are renamed to meaningful names.
-- '?' placeholders in the source become NULL.
select
    a1::int                              as district_id,
    a2                                   as district_name,
    a3                                   as region,
    a4::int                              as inhabitants,
    a5::int                              as municipalities_under_500,
    a6::int                              as municipalities_500_to_1999,
    a7::int                              as municipalities_2000_to_9999,
    a8::int                              as municipalities_10000_plus,
    a9::int                              as cities,
    a10::numeric(5,1)                    as urban_inhabitants_pct,
    a11::int                             as average_salary,
    nullif(a12, '?')::numeric(5,2)       as unemployment_rate_1995,
    nullif(a13, '?')::numeric(5,2)       as unemployment_rate_1996,
    a14::int                             as entrepreneurs_per_1000,
    nullif(a15, '?')::int                as crimes_1995,
    nullif(a16, '?')::int                as crimes_1996
from {{ source('staging', 'berka_district') }}
