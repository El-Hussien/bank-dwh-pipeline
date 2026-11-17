-- Which client may use which account, and in what role (OWNER / DISPONENT).
-- A bridge table because clients and accounts are many-to-many.
select
    disp_id::int    as disposition_id,
    account_id::int as account_id,
    client_id::int  as client_id,
    type            as disposition_type
from {{ source('staging', 'berka_disp') }}
