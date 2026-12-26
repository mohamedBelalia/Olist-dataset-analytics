-- Product dimension: one row per product.
-- Hierarchy: product -> category (Portuguese and English names).

with products as (

    select * from {{ ref('stg_products') }}

),

translation as (

    select * from {{ ref('stg_category_translation') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['products.product_id']) }} as product_key,
    products.product_id,
    products.product_category_name,
    translation.product_category_name_english,
    products.product_weight_g,
    products.product_volume_cm3
from products
left join translation
    on products.product_category_name = translation.product_category_name
