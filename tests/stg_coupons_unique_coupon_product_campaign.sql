-- fails if a coupon has the same product twice in the same campaign
select
    coupon_upc,
    product_id,
    campaign_id,
    count(*) as row_count
from {{ ref('stg_coupons') }}
group by coupon_upc, product_id, campaign_id
having count(*) > 1
