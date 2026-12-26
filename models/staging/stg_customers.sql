-- One row per customer_id (= one per order).
-- The real customer is customer_unique_id: grouping is done in dim_customers.

with source as (

    select * from {{ source('olist', 'olist_customers_dataset') }}

)

select
    customer_id,
    customer_unique_id,
    cast(customer_zip_code_prefix as varchar)   as customer_zip_code_prefix,  -- text: keeps leading zeros
    lower(trim(customer_city))                  as customer_city,
    upper(trim(customer_state))                 as customer_state
from source
