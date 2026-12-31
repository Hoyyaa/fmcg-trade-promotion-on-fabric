{{ config(materialized='table') }}

-- the same coupon_upc can be in more than one campaign, so the key needs both
select distinct
    cast(concat(coupon_upc, '-', campaign_id) as varchar(40)) as coupon_key,
    coupon_upc,
    campaign_id
from {{ ref('stg_coupons') }}
