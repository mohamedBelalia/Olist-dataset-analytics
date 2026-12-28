
with payments as (

    select * from {{ ref('stg_payments') }}

),

amount_per_type as (

    select
        order_id,
        payment_type,
        sum(payment_value) as type_amount
    from payments
    group by order_id, payment_type

),

main_type as (

    select
        order_id,
        payment_type as main_payment_type
    from amount_per_type
    qualify row_number() over (
        partition by order_id
        order by type_amount desc, payment_type    -- payment_type: deterministic tie-break
    ) = 1

),

totals as (

    select
        order_id,
        sum(payment_value)                  as payment_value,
        max(payment_installments)           as payment_installments,
        count(*)                            as nb_payments,
        count(distinct payment_type)        as nb_payment_types
    from payments
    group by order_id

)

select
    totals.order_id,
    main_type.main_payment_type,
    totals.payment_value,
    totals.payment_installments,
    totals.nb_payments,
    totals.nb_payment_types
from totals
inner join main_type using (order_id)
