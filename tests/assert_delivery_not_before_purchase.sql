-- Business test (example given in the assignment):
-- an order can never be delivered before it was purchased.
-- The test FAILS if this query returns at least one row.

select
    order_id,
    order_purchase_date_key,
    order_delivered_customer_date_key
from {{ ref('fct_orders') }}
where order_delivered_customer_date_key is not null
  and order_delivered_customer_date_key < order_purchase_date_key   -- YYYYMMDD keys compare like dates
