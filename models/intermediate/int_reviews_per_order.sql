-- One row per reviewed order: the MOST RECENT review is kept (Livrable 2, section 2 and 4).
-- 547 orders have several reviews in the raw data. Keeping one review per order
-- prevents an order from weighing more than the others in the average score.

with reviews as (

    select * from {{ ref('stg_reviews') }}

),

ranked as (

    select
        *,
        count(*) over (partition by order_id) as nb_reviews
    from reviews
    qualify row_number() over (
        partition by order_id
        order by review_answer_timestamp desc, review_creation_date desc, review_id
    ) = 1

)

select
    order_id,
    review_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp,
    nb_reviews
from ranked
