select
    c.card_id::int   as card_id,
    c.disp_id::int   as disposition_id,
    d.account_id::int as account_id,
    d.client_id::int  as client_id,
    c.type            as card_type,
    {{ yymmdd_to_date('c.issued') }} as issued_date
from {{ source('staging', 'berka_card') }} c
left join {{ source('staging', 'berka_disp') }} d on d.disp_id = c.disp_id
