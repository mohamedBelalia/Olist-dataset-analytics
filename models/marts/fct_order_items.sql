

with items as (

    select * from {{ ref('stg_order_items') }}

),

orders as (

    select
        order_id,
        order_status,
        order_purchase_timestamp,
        customer_unique_id,
        main_payment_type,
        is_valid_order
    from {{ ref('int_orders_enriched') }}

)

select
    -- degenerate dimensions
    items.order_id,
    items.order_item_id,
    orders.order_status,

    -- foreign keys
    cast(strftime(orders.order_purchase_timestamp, '%Y%m%d') as integer) as order_purchase_date_key,
    {{ dbt_utils.generate_surrogate_key(['orders.customer_unique_id']) }} as customer_key,
    {{ dbt_utils.generate_surrogate_key(['items.product_id']) }}           as product_key,
    {{ dbt_utils.generate_surrogate_key(['items.seller_id']) }}            as seller_key,
    case when orders.main_payment_type is not null
         then {{ dbt_utils.generate_surrogate_key(['orders.main_payment_type']) }}
    end                                                                     as payment_type_key,

    -- flag
    orders.is_valid_order,

    -- measures
    items.price,
    items.freight_value

from items
inner join orders on items.order_id = orders.order_id
