{{ config(materialized='table') }}

select
    store_id,
    max(has_promotion_data) as has_promotion_data,
    sum(has_promotion_data) as promotion_week_count,
    -- weeks with sales only, a promotion alone does not show the store was selling
    min(case when has_sales = 1 then week_no end) as first_week_no,
    max(case when has_sales = 1 then week_no end) as last_week_no
from {{ ref('int_store_week_coverage') }}
group by store_id
