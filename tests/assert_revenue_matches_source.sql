-- Reconciliation test: the revenue in the star schema must equal the revenue
-- in the raw file (no line lost or duplicated by the joins of the pipeline).
-- Compares total price and total freight of fct_order_items with the raw
-- olist_order_items_dataset table. Fails if the difference is above 1 cent.

with source_totals as (

    select
        round(sum(price), 2)          as total_price,
        round(sum(freight_value), 2)  as total_freight
    from {{ source('olist', 'olist_order_items_dataset') }}

),

mart_totals as (

    select
        round(sum(price), 2)          as total_price,
        round(sum(freight_value), 2)  as total_freight
    from {{ ref('fct_order_items') }}

)

select
    source_totals.total_price    as source_price,
    mart_totals.total_price      as mart_price,
    source_totals.total_freight  as source_freight,
    mart_totals.total_freight    as mart_freight
from source_totals
cross join mart_totals
where abs(source_totals.total_price   - mart_totals.total_price)   > 0.01
   or abs(source_totals.total_freight - mart_totals.total_freight) > 0.01
