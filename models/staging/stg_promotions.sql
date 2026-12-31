{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='week_no',
    on_schema_change='fail'
) }}

-- repeated keys stay as they are, int_promotions merges them
select
    cast(PRODUCT_ID as int) as product_id,
    cast(STORE_ID as int) as store_id,
    cast(WEEK_NO as int) as week_no,
    cast(display as varchar(10)) as display_code,
    cast(mailer as varchar(10)) as mailer_code,
    cast(_load_ts as datetime2(6)) as _loaded_at
from {{ source('bronze', 'causal_data') }}
{% if is_incremental() %}
-- weeks loaded since the last run; take the whole week, because the old one is deleted
where WEEK_NO in (
    select WEEK_NO
    from {{ source('bronze', 'causal_data') }}
    group by WEEK_NO
    having max(_load_ts) > (select coalesce(max(_loaded_at), '1900-01-01') from {{ this }})
)
{% endif %}
