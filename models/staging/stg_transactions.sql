{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='week_no',
    on_schema_change='fail'
) }}

select
    cast(household_key as int) as household_key,
    cast(BASKET_ID as bigint) as basket_id,
    cast(PRODUCT_ID as int) as product_id,
    cast(STORE_ID as int) as store_id,
    cast(DAY as int) as trans_day,
    cast(WEEK_NO as int) as week_no,
    dateadd(day, cast(DAY as int) - 1, cast('{{ var("day_1_date") }}' as date)) as sale_date,
    cast(TRANS_TIME as varchar(4)) as trans_time,
    cast(QUANTITY as int) as quantity,
    {{ to_money('SALES_VALUE') }} as sales_value,
    {{ to_money('RETAIL_DISC') }} as retail_disc,
    {{ to_money('COUPON_DISC') }} as coupon_disc,
    {{ to_money('COUPON_MATCH_DISC') }} as coupon_match_disc,
    cast(_load_ts as datetime2(6)) as _loaded_at
from {{ source('bronze', 'transaction_data') }}
{% if is_incremental() %}
-- weeks loaded since the last run; take the whole week, because the old one is deleted
where WEEK_NO in (
    select WEEK_NO
    from {{ source('bronze', 'transaction_data') }}
    group by WEEK_NO
    having max(_load_ts) > (select coalesce(max(_loaded_at), '1900-01-01') from {{ this }})
)
{% endif %}
