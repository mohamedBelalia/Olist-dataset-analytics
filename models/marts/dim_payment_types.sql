-- Payment type dimension: one row per payment type (5 values).

with payment_types as (

    select distinct payment_type from {{ ref('stg_payments') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['payment_type']) }} as payment_type_key,
    payment_type,
    case payment_type
        when 'credit_card' then 'Credit card'
        when 'boleto'      then 'Boleto (bank slip)'
        when 'voucher'     then 'Voucher'
        when 'debit_card'  then 'Debit card'
        when 'not_defined' then 'Not defined'
    end                                                       as payment_type_label
from payment_types
