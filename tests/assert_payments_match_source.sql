-- Reconciliation test: consolidating several payments into one row per order
-- must not change the total amount paid.
-- Compares the total payment_value of fct_orders with the raw payments table.
-- Fails if the difference is above 1 cent.

with source_total as (

    select round(sum(payment_value), 2) as total_paid
    from {{ source('olist', 'olist_order_payments_dataset') }}

),

mart_total as (

    select round(sum(payment_value), 2) as total_paid
    from {{ ref('fct_orders') }}

)

select
    source_total.total_paid  as source_total_paid,
    mart_total.total_paid    as mart_total_paid
from source_total
cross join mart_total
where abs(source_total.total_paid - mart_total.total_paid) > 0.01
