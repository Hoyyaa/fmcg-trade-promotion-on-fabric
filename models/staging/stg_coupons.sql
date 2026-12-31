-- the source repeats some rows exactly; group by keeps one of each
select
    cast(COUPON_UPC as bigint) as coupon_upc,
    cast(PRODUCT_ID as int) as product_id,
    cast(CAMPAIGN as int) as campaign_id,
    cast(max(_load_ts) as datetime2(6)) as _loaded_at
from {{ source('bronze', 'coupon') }}
group by COUPON_UPC, PRODUCT_ID, CAMPAIGN
