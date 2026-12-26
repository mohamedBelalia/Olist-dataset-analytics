-- Business test: the is_late flag (KPI 7 and 11) must agree with the dates.
-- For every delivered order:
--   is_late = 1  <=>  delivery date > promised date
-- Fails if one order has a flag that contradicts its dates.

select
    order_id,
    order_delivered_customer_date_key,
    order_estimated_delivery_date_key,
    is_late
from {{ ref('fct_orders') }}
where is_delivered = 1
  and is_late <> case
                     when order_delivered_customer_date_key > order_estimated_delivery_date_key then 1
                     else 0
                 end
