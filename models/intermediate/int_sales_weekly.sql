{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='week_no',
    on_schema_change='fail'
) }}

-- a week with no sales has no row here
select
    product_id,
    store_id,
    week_no,
    cast(sum(sales_value) as decimal(18, 2)) as sales_value,
    sum(cast(quantity as bigint)) as quantity,
    cast(sum(retail_disc) as decimal(18, 2)) as retail_disc,
    cast(sum(coupon_disc) as decimal(18, 2)) as coupon_disc,
    cast(sum(coupon_match_disc) as decimal(18, 2)) as coupon_match_disc,
    count(distinct basket_id) as basket_count,
    count(distinct household_key) as household_count,
    max(_loaded_at) as _loaded_at
from {{ ref('stg_transactions') }}
{% if is_incremental() %}
-- weeks loaded since the last run; take the whole week, because the old one is deleted
where week_no in (
    select week_no
    from {{ ref('stg_transactions') }}
    group by week_no
    having max(_loaded_at) > (select coalesce(max(_loaded_at), '1900-01-01') from {{ this }})
)
{% endif %}
group by product_id, store_id, week_no
