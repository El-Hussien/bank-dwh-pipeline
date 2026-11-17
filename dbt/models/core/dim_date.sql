-- One row per calendar day covering the Berka period (1993-1998) plus a 1999 buffer.
with spine as (
    select g.d::date as full_date
    from generate_series('1993-01-01'::date, '1999-12-31'::date, interval '1 day') as g(d)
)
select
    to_char(full_date, 'YYYYMMDD')::int           as date_key,
    full_date,
    extract(year    from full_date)::int          as year_number,
    extract(quarter from full_date)::int          as quarter_number,
    extract(month   from full_date)::int          as month_number,
    to_char(full_date, 'FMMonth')                 as month_name,
    extract(day     from full_date)::int          as day_of_month,
    extract(isodow  from full_date)::int          as iso_day_of_week,
    to_char(full_date, 'FMDay')                   as day_name,
    extract(isodow from full_date) in (6, 7)      as is_weekend
from spine
