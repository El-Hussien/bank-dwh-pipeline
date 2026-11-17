-- Grain: one row per transaction.
-- Source amounts are always positive; direction comes from the transaction type,
-- so signed_amount (+credit / -debit) is derived here for easy aggregation.
-- Blank, whitespace-only and NULL codes are all normalised to 'UNSPECIFIED'.
-- A code that is NOT blank but missing from the lookup seeds yields NULL and is
-- caught by the not_null tests (so new unmapped codes cannot slip through silently).
with trans as (
    select
        trans_id::bigint                          as transaction_id,
        account_id::int                           as account_id,
        {{ yymmdd_to_date('date') }}              as transaction_date,
        type                                      as type_code,
        nullif(btrim(operation), '')              as operation_code,
        amount::numeric(14,2)                     as amount,
        balance::numeric(14,2)                    as balance_after,
        nullif(btrim(k_symbol), '')               as category_code,
        nullif(btrim(bank), '')                   as partner_bank,
        nullif(btrim(account), '')                as partner_account
    from {{ source('staging', 'berka_trans') }}
)
select
    t.transaction_id,
    t.account_id,
    to_char(t.transaction_date, 'YYYYMMDD')::int  as transaction_date_key,
    t.transaction_date,
    ty.direction,
    t.amount,
    case when ty.direction = 'CREDIT' then t.amount else -t.amount end as signed_amount,
    t.balance_after,
    case when t.operation_code is null then 'UNSPECIFIED' else op.operation end  as operation,
    case when t.category_code  is null then 'UNSPECIFIED' else cat.category end  as category,
    t.partner_bank,
    t.partner_account
from trans t
left join {{ ref('ref_transaction_type') }}      ty  on ty.type_code        = t.type_code
left join {{ ref('ref_transaction_operation') }} op  on op.operation_code   = t.operation_code
left join {{ ref('ref_transaction_category') }}  cat on cat.category_code   = t.category_code
