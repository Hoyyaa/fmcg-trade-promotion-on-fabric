select
    cast(household_key as int) as household_key,
    cast(DAY as int) as redemption_day,
    dateadd(day, cast(DAY as int) - 1, cast('{{ var("day_1_date") }}' as date)) as redemption_date,
    cast(COUPON_UPC as bigint) as coupon_upc,
    cast(CAMPAIGN as int) as campaign_id,
    cast(_load_ts as datetime2(6)) as _loaded_at
from {{ source('bronze', 'coupon_redempt') }}
