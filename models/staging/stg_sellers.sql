-- One row per seller. Cleans 17 malformed city names found in the raw data,
-- e.g. 'sao paulo / sao paulo' -> 'sao paulo', 'sbc/sp' -> 'sbc',
-- and an e-mail address or a zip code typed in the city field -> null.

with source as (

    select * from {{ source('olist', 'olist_sellers_dataset') }}

),

cleaned as (

    select
        seller_id,
        cast(seller_zip_code_prefix as varchar)              as seller_zip_code_prefix,
        trim(split_part(lower(seller_city), '/', 1))         as seller_city,
        upper(trim(seller_state))                            as seller_state
    from source

)

select
    seller_id,
    seller_zip_code_prefix,
    case
        when seller_city like '%@%' then null      -- e-mail typed instead of the city
        when regexp_matches(seller_city, '^[0-9]+$') then null   -- zip code typed instead of the city
        else seller_city
    end                                                       as seller_city,
    seller_state
from cleaned
