-- Seller dimension: one row per seller.
-- Hierarchy: city -> state -> region (region from seed_state_region, IBGE).

with sellers as (

    select * from {{ ref('stg_sellers') }}

),

regions as (

    select * from {{ ref('seed_state_region') }}

),

geolocation as (

    select * from {{ ref('stg_geolocation') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['sellers.seller_id']) }} as seller_key,
    sellers.seller_id,
    sellers.seller_zip_code_prefix,
    sellers.seller_city,
    sellers.seller_state,
    regions.state_name                  as seller_state_name,
    regions.region_name                 as seller_region,
    geolocation.geolocation_lat,
    geolocation.geolocation_lng
from sellers
left join regions     on sellers.seller_state           = regions.state_code
left join geolocation on sellers.seller_zip_code_prefix = geolocation.zip_code_prefix
