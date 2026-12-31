{{ config(materialized='table') }}

with last_sale as (
    select max(trans_day) as last_day
    from {{ ref('stg_transactions') }}
),

-- distinct, because one coupon covers many products and each can be bought many times
repurchases as (
    select distinct
        r.household_key,
        r.redemption_day,
        r.coupon_upc,
        r.campaign_id
    from {{ ref('stg_coupon_redemptions') }} as r
    inner join {{ ref('stg_coupons') }} as c
        on r.coupon_upc = c.coupon_upc
        and r.campaign_id = c.campaign_id
    inner join {{ ref('stg_transactions') }} as t
        on r.household_key = t.household_key
        and c.product_id = t.product_id
        -- 8 weeks, starting the day after the coupon was used
        and t.trans_day between r.redemption_day + 1 and r.redemption_day + 56
)

select
    r.household_key,
    r.campaign_id,
    r.coupon_upc,
    r.redemption_day,
    r.redemption_date,
    case
        when r.redemption_day + 56 > l.last_day then null
        when p.household_key is not null then 1
        else 0
    end as bought_again,
    cast(concat(r.coupon_upc, '-', r.campaign_id) as varchar(40)) as coupon_key
from {{ ref('stg_coupon_redemptions') }} as r
cross join last_sale as l
left join repurchases as p
    on r.household_key = p.household_key
    and r.redemption_day = p.redemption_day
    and r.coupon_upc = p.coupon_upc
    and r.campaign_id = p.campaign_id
