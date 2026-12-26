-- One row per product.
-- - Missing category (610 products) -> 'unknown' (Livrable 2, section 4)
-- - Fixes the column name typos of the raw file ("lenght" -> "length")
-- - Weight 0 g (4 products) is impossible -> null
-- - Adds product_volume_cm3 = length x height x width

with source as (

    select * from {{ source('olist', 'olist_products_dataset') }}

)

select
    product_id,
    coalesce(product_category_name, 'unknown')            as product_category_name,
    cast(product_name_lenght        as integer)           as product_name_length,
    cast(product_description_lenght as integer)           as product_description_length,
    cast(product_photos_qty         as integer)           as product_photos_qty,
    cast(nullif(product_weight_g, 0) as integer)          as product_weight_g,
    cast(product_length_cm          as integer)           as product_length_cm,
    cast(product_height_cm          as integer)           as product_height_cm,
    cast(product_width_cm           as integer)           as product_width_cm,
    cast(product_length_cm * product_height_cm * product_width_cm as integer)
                                                          as product_volume_cm3
from source
