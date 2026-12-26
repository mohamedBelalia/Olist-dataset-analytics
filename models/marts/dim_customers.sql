-- Customer dimension: one row per REAL customer (customer_unique_id).
-- 99,441 customer_id (one per order) -> 96,096 customers (Livrable 2, section 4).
-- 250 customers ordered from several addresses: the address of their most recent order is kept.
-- Hierarchy: city -> state -> region (region from seed_state_region, IBGE).

with orders as (

    select order_id, customer_id, order_purchase_timestamp
    from {{ ref('stg_orders') }}

),

customers as (

    select * from {{ ref('stg_customers') }}

),

latest_address as (

    select customers.*
    from customers
    inner join orders on customers.customer_id = orders.customer_id
    qualify row_number() over (
        partition by customers.customer_unique_id
        order by orders.order_purchase_timestamp desc, customers.customer_id
    ) = 1

),

regions as (

    select * from {{ ref('seed_state_region') }}

),

geolocation as (

    select * from {{ ref('stg_geolocation') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['latest_address.customer_unique_id']) }} as customer_key,
    latest_address.customer_unique_id,
    latest_address.customer_zip_code_prefix,
    latest_address.customer_city,
    latest_address.customer_state,
    regions.state_name                  as customer_state_name,
    regions.region_name                 as customer_region,
    geolocation.geolocation_lat,
    geolocation.geolocation_lng
from latest_address
left join regions     on latest_address.customer_state           = regions.state_code
left join geolocation on latest_address.customer_zip_code_prefix = geolocation.zip_code_prefix
