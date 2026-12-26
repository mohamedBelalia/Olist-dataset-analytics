-- Business test: dim_customers must hold exactly one row per real customer
-- (customer_unique_id) found in the raw data: 96,096 customers.
-- Fails if a customer is missing from the dimension or if the counts differ.

with source_customers as (

    select count(distinct customer_unique_id) as nb_customers
    from {{ source('olist', 'olist_customers_dataset') }}

),

dim_customers as (

    select count(*) as nb_customers
    from {{ ref('dim_customers') }}

)

select
    source_customers.nb_customers  as source_nb_customers,
    dim_customers.nb_customers     as dim_nb_customers
from source_customers
cross join dim_customers
where source_customers.nb_customers <> dim_customers.nb_customers
