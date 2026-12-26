-- Portuguese -> English category names.
-- Completes the raw table with the categories it does not translate (Livrable 2, section 4):
--   - pc_gamer                                        (missing in the raw file)
--   - portateis_cozinha_e_preparadores_de_alimentos   (missing in the raw file)
--   - unknown                                         (products without category, see stg_products)

with source as (

    select
        trim(product_category_name)          as product_category_name,
        trim(product_category_name_english)  as product_category_name_english
    from {{ source('olist', 'product_category_name_translation') }}

),

missing_translations as (

    select * from (values
        ('pc_gamer',                                       'pc_gamer'),
        ('portateis_cozinha_e_preparadores_de_alimentos',  'portable_kitchen_food_preparers'),
        ('unknown',                                        'unknown')
    ) as t (product_category_name, product_category_name_english)

)

select * from source
union all
select * from missing_translations
