-- Grain: one row per standing payment order.
select
    o.order_id::int                       as order_id,
    o.account_id::int                     as account_id,
    nullif(btrim(o.bank_to), '')          as partner_bank,
    nullif(btrim(o.account_to), '')       as partner_account,
    o.amount::numeric(14,2)               as amount,
    case when nullif(btrim(o.k_symbol), '') is null then 'UNSPECIFIED'
         else cat.category end            as category
from {{ source('staging', 'berka_order') }} o
left join {{ ref('ref_transaction_category') }} cat
       on cat.category_code = nullif(btrim(o.k_symbol), '')
