{{ config(materialized='table') }}

-- every store and week seen in sales or promotions
select
    coalesce(s.store_id, p.store_id) as store_id,
    coalesce(s.week_no, p.week_no) as week_no,
    case when s.store_id is not null then 1 else 0 end as has_sales,
    -- 0 means unknown, not "no promotion"
    case when p.store_id is not null then 1 else 0 end as has_promotion_data,
    -- a very low count can mean incomplete data
    coalesce(p.product_count, 0) as promoted_product_count
from (
    select distinct store_id, week_no
    from {{ ref('int_sales_weekly') }}
) as s
full outer join (
    select store_id, week_no, count(*) as product_count
    from {{ ref('int_promotions') }}
    group by store_id, week_no
) as p on s.store_id = p.store_id and s.week_no = p.week_no
