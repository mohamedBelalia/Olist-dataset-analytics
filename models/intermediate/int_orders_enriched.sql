-- One row per order, with the business rules of Livrable 2 (section 2 "Règles de calcul"):
-- - is_valid_order : 0 for canceled / unavailable orders -> excluded from SALES KPIs (status kept)
-- - is_delivered   : 1 only if status = delivered AND a real delivery date exists
--                    -> delay KPIs (6, 7, 11) are computed on these orders only
-- - delivery_days  : days between purchase and delivery            (KPI 6)
-- - is_late        : delivered after the promised date (1) or not (0) (KPI 7, 11)
-- - customer_unique_id : the real customer, used by dim_customers  (KPI 5)
-- - payments and review consolidated per order (one row each)

with orders as (

    select * from {{ ref('stg_orders') }}

),

customers as (

    select customer_id, customer_unique_id from {{ ref('stg_customers') }}

),

payments as (

    select * from {{ ref('int_payments_per_order') }}

),

reviews as (

    select * from {{ ref('int_reviews_per_order') }}

),

joined as (

    select
        orders.*,
        customers.customer_unique_id,
        payments.main_payment_type,
        payments.payment_value,
        payments.payment_installments,
        reviews.review_score,

        case when orders.order_status in ('canceled', 'unavailable') then 0 else 1 end
            as is_valid_order,

        case when orders.order_status = 'delivered'
              and orders.order_delivered_customer_date is not null then 1 else 0 end
            as is_delivered

    from orders
    inner join customers on orders.customer_id = customers.customer_id
    left join payments   on orders.order_id    = payments.order_id   -- 1 order has no payment
    left join reviews    on orders.order_id    = reviews.order_id    -- 768 orders have no review

)

select
    order_id,
    customer_id,
    customer_unique_id,
    order_status,
    is_valid_order,
    is_delivered,

    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,

    -- delays: only for delivered orders, null otherwise
    case when is_delivered = 1 then
        date_diff('day', cast(order_purchase_timestamp as date), cast(order_delivered_customer_date as date))
    end                                                                     as delivery_days,

    case when is_delivered = 1 then
        date_diff('day', cast(order_estimated_delivery_date as date), cast(order_delivered_customer_date as date))
    end                                                                     as delay_vs_estimate_days,

    case when is_delivered = 1 then
        case when cast(order_delivered_customer_date as date)
                > cast(order_estimated_delivery_date as date) then 1 else 0 end
    end                                                                     as is_late,

    main_payment_type,
    payment_value,
    payment_installments,
    review_score
from joined
