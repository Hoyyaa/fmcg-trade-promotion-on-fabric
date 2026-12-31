{{ config(materialized='table') }}

select
    coupon_upc,
    product_id,
    campaign_id,
    cast(concat(coupon_upc, '-', campaign_id) as varchar(40)) as coupon_key
from {{ ref('stg_coupons') }}
