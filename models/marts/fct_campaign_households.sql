{{ config(materialized='table') }}

-- count redemptions first, so the join keeps one row per household and campaign
with redemptions as (
    select
        household_key,
        campaign_id,
        count(*) as redemption_count,
        min(redemption_day) as first_redemption_day
    from {{ ref('stg_coupon_redemptions') }}
    group by household_key, campaign_id
)

select
    c.household_key,
    c.campaign_id,
    coalesce(r.redemption_count, 0) as redemption_count,
    case when r.household_key is not null then 1 else 0 end as has_redeemed,
    r.first_redemption_day
from {{ ref('stg_campaign_households') }} as c
left join redemptions as r
    on c.household_key = r.household_key
    and c.campaign_id = r.campaign_id
