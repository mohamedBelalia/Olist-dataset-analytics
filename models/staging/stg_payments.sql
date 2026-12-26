-- One row per payment of an order (an order can have several payments).
-- Consolidation per order is done in the intermediate layer.

with source as (

    select * from {{ source('olist', 'olist_order_payments_dataset') }}

)

select
    order_id,
    cast(payment_sequential   as integer)       as payment_sequential,
    lower(trim(payment_type))                   as payment_type,
    cast(payment_installments as integer)       as payment_installments,
    cast(payment_value        as decimal(10, 2)) as payment_value
from source
