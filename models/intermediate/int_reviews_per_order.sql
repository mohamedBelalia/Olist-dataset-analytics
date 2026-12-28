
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
