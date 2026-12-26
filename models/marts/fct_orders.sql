-- Fact table at ORDER grain: 1 row = 1 order (Livrable 2, section 3).
-- Measures: payment_value, payment_installments, delivery_days, is_late, review_score.
-- Degenerate dimensions: order_id, order_status.
-- dim_date is used 3 times (role-playing): purchase, delivery, estimated delivery.
-- Sales KPIs filter on is_valid_order = 1; delay KPIs on is_delivered = 1.

with orders as (

    select * from {{ ref('int_orders_enriched') }}

)

select
    -- degenerate dimensions
    order_id,
    order_status,

    -- foreign keys
    cast(strftime(order_purchase_timestamp,      '%Y%m%d') as integer) as order_purchase_date_key,
    cast(strftime(order_delivered_customer_date, '%Y%m%d') as integer) as order_delivered_customer_date_key,
    cast(strftime(order_estimated_delivery_date, '%Y%m%d') as integer) as order_estimated_delivery_date_key,
    {{ dbt_utils.generate_surrogate_key(['customer_unique_id']) }}     as customer_key,
    case when main_payment_type is not null
         then {{ dbt_utils.generate_surrogate_key(['main_payment_type']) }}
    end                                                                 as payment_type_key,

    -- flags (business rules from the intermediate layer)
    is_valid_order,
    is_delivered,

    -- measures
    payment_value,
    payment_installments,
    delivery_days,
    delay_vs_estimate_days,
    is_late,
    review_score

from orders
