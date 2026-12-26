-- One row per zip code prefix (1,000,163 raw rows -> about 19,000 prefixes).
-- - Points outside Brazil's bounding box (42 rows) are removed before averaging
-- - Coordinates = average of all the points of the prefix (Livrable 2, section 4)

with source as (

    select * from {{ source('olist', 'olist_geolocation_dataset') }}

),

inside_brazil as (

    select *
    from source
    where geolocation_lat between -33.75 and 5.27      -- southernmost / northernmost points of Brazil
      and geolocation_lng between -73.99 and -34.79    -- westernmost / easternmost points of Brazil

)

select
    cast(geolocation_zip_code_prefix as varchar)  as zip_code_prefix,
    avg(geolocation_lat)                          as geolocation_lat,
    avg(geolocation_lng)                          as geolocation_lng,
    count(*)                                      as nb_raw_points
from inside_brazil
group by 1
