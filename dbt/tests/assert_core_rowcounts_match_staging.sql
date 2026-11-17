-- No rows may be lost or duplicated between staging and core.
-- Returns one row per table whose counts differ (a passing test returns nothing).
with checks as (
    select 'fct_transaction' as model, (select count(*) from {{ ref('fct_transaction') }})    as core_rows, (select count(*) from {{ source('staging', 'berka_trans') }})    as staging_rows
    union all
    select 'fct_loan',           (select count(*) from {{ ref('fct_loan') }}),           (select count(*) from {{ source('staging', 'berka_loan') }})
    union all
    select 'fct_standing_order', (select count(*) from {{ ref('fct_standing_order') }}), (select count(*) from {{ source('staging', 'berka_order') }})
    union all
    select 'dim_account',        (select count(*) from {{ ref('dim_account') }}),        (select count(*) from {{ source('staging', 'berka_account') }})
    union all
    select 'dim_client',         (select count(*) from {{ ref('dim_client') }}),         (select count(*) from {{ source('staging', 'berka_client') }})
    union all
    select 'dim_district',       (select count(*) from {{ ref('dim_district') }}),       (select count(*) from {{ source('staging', 'berka_district') }})
    union all
    select 'dim_card',           (select count(*) from {{ ref('dim_card') }}),           (select count(*) from {{ source('staging', 'berka_card') }})
    union all
    select 'bridge_disposition', (select count(*) from {{ ref('bridge_disposition') }}), (select count(*) from {{ source('staging', 'berka_disp') }})
)
select * from checks where core_rows <> staging_rows
