-- fails if a row has no display and no mailer: every model after this counts a row as a promotion
select
    product_id,
    store_id,
    week_no
from {{ ref('int_promotions') }}
where has_display = 0 and has_mailer = 0
