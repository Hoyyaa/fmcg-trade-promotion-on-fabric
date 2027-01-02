{{ config(materialized='table') }}

select
    b.product_id,
    b.store_id,
    b.week_no,
    p.display_code,
    p.mailer_code,
    p.has_display,
    p.has_mailer,
    b.sales_value,
    b.quantity,
    coalesce(s.retail_disc, 0) as retail_disc,
    coalesce(s.coupon_disc, 0) as coupon_disc,
    coalesce(s.coupon_match_disc, 0) as coupon_match_disc,
    -- discounts are negative, so subtracting adds them back
    b.sales_value - coalesce(s.retail_disc, 0) - coalesce(s.coupon_match_disc, 0) as regular_sales_value,
    b.baseline_sales_value,
    b.baseline_regular_sales_value,
    b.baseline_quantity,
    b.non_promo_week_count,
    b.baseline_status,
    -- NULL when there is no baseline
    b.sales_value - b.baseline_sales_value as incremental_sales_value,
    b.quantity - b.baseline_quantity as incremental_quantity,
    -- assumed rates; the cost is NULL without a baseline too, so ROI uses the same rows for both
    (b.sales_value - b.baseline_sales_value) * a.margin_pct as incremental_margin_value,
    case when b.baseline_status = 'ok' then b.sales_value * a.promo_cost_pct end as promo_cost_value,
    -- first sale in the 8 weeks before, so the earlier weeks count as 0 and the baseline is too low
    case when f.first_week_no between b.week_no - 8 and b.week_no - 1 then 1 else 0 end as is_new_product,
    case when w.is_uplift_week = 1 and d.is_fuel = 0 then 1 else 0 end as is_uplift_scope
from {{ ref('int_promo_baseline') }} as b
join {{ ref('int_promotions') }} as p
    on b.product_id = p.product_id and b.store_id = p.store_id and b.week_no = p.week_no
left join {{ ref('int_sales_weekly') }} as s
    on b.product_id = s.product_id and b.store_id = s.store_id and b.week_no = s.week_no
left join (
    select product_id, min(week_no) as first_week_no
    from {{ ref('int_sales_weekly') }}
    group by product_id
) as f on b.product_id = f.product_id
left join {{ ref('dim_product') }} as d on b.product_id = d.product_id
left join {{ ref('promo_assumptions') }} as a on d.department = a.department
left join {{ ref('dim_week') }} as w on b.week_no = w.week_no
