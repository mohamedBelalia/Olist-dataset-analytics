-- Fact table at ORDER LINE grain: 1 row = 1 product of an order (Livrable 2, section 3).
-- Measures: price (revenue, KPI 1, 3, 4, 8), freight_value (KPI 8).
-- Degenerate dimensions: order_id, order_item_id, order_status.
-- Order-level attributes copied on each line (Kimball "header attributes on line facts"):
--   payment_type_key -> average basket by payment type (KPI 3)
--   is_valid_order   -> revenue excludes canceled / unavailable orders (KPI 1)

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
