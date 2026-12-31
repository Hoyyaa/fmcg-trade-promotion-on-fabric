-- fails if a product appears twice in the same store and week
select
    product_id,
    store_id,
    week_no,
    count(*) as row_count
from {{ ref('int_promo_baseline') }}
group by product_id, store_id, week_no
having count(*) > 1
