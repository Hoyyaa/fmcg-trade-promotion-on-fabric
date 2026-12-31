-- fails if a household uses the same coupon twice on the same day in the same campaign
select
    household_key,
    redemption_day,
    coupon_upc,
    campaign_id,
    count(*) as row_count
from {{ ref('fct_coupon_redemptions') }}
group by household_key, redemption_day, coupon_upc, campaign_id
having count(*) > 1
