-- Date dimension: one row per day from 2016-01-01 to 2018-12-31
-- (covers every purchase, delivery and estimated delivery date of the dataset).
-- Hierarchy: day -> month -> quarter -> year.
-- Enriched with public holidays and retail events (seed_holidays).
-- Role-playing dimension: used 3 times by fct_orders (purchase, delivery, estimated delivery).

with spine as (

    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('2016-01-01' as date)",
        end_date="cast('2019-01-01' as date)"
    ) }}

),

days as (

    select cast(date_day as date) as date_day from spine

),

holidays as (

    select * from {{ ref('seed_holidays') }}

)

select
    cast(strftime(days.date_day, '%Y%m%d') as integer)        as date_key,      -- YYYYMMDD
    days.date_day                                              as date,
    isodow(days.date_day)                                      as day_of_week_number,   -- 1 = Monday
    dayname(days.date_day)                                     as day_of_week,
    case when isodow(days.date_day) in (6, 7) then 1 else 0 end as is_weekend,
    day(days.date_day)                                         as day_of_month,
    month(days.date_day)                                       as month,
    monthname(days.date_day)                                   as month_name,
    strftime(days.date_day, '%Y-%m')                           as year_month,
    quarter(days.date_day)                                     as quarter,
    'Q' || quarter(days.date_day)                              as quarter_name,
    year(days.date_day)                                        as year,
    case when holidays.event_type = 'public_holiday' then 1 else 0 end as is_holiday,
    case when holidays.event_type = 'public_holiday' then holidays.holiday_name end as holiday_name,
    case when holidays.event_type = 'commercial_event' then holidays.holiday_name end as commercial_event
from days
left join holidays on days.date_day = holidays.holiday_date
