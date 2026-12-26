-- One row per product in an order. Amounts typed as decimal(10,2) (BRL).

with source as (

    select * from {{ source('olist', 'olist_order_items_dataset') }}

)

select
    order_id,
    cast(order_item_id as integer)              as order_item_id,
    product_id,
    seller_id,
    cast(shipping_limit_date as timestamp)      as shipping_limit_date,
    cast(price         as decimal(10, 2))       as price,
    cast(freight_value as decimal(10, 2))       as freight_value
from source
