{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='week_no',
    on_schema_change='fail'
) }}

select
    product_id,
    store_id,
    week_no,
    -- 'M' means more than one code, see stg_promotions for each one
    cast(case
        when max(nullif(display_code, '0')) is null then '0'
        when min(nullif(display_code, '0')) = max(nullif(display_code, '0')) then max(nullif(display_code, '0'))
        else 'M'
    end as varchar(10)) as display_code,
    cast(case
        when max(nullif(mailer_code, '0')) is null then '0'
        when min(nullif(mailer_code, '0')) = max(nullif(mailer_code, '0')) then max(nullif(mailer_code, '0'))
        else 'M'
    end as varchar(10)) as mailer_code,
    max(case when display_code <> '0' then 1 else 0 end) as has_display,
    max(case when mailer_code <> '0' then 1 else 0 end) as has_mailer,
    max(_loaded_at) as _loaded_at
from {{ ref('stg_promotions') }}
{% if is_incremental() %}
-- weeks loaded since the last run; take the whole week, because the old one is deleted
where week_no in (
    select week_no
    from {{ ref('stg_promotions') }}
    group by week_no
    having max(_loaded_at) > (select coalesce(max(_loaded_at), '1900-01-01') from {{ this }})
)
{% endif %}
group by product_id, store_id, week_no
