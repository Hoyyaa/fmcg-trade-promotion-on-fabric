-- table, not incremental: reloading one week also changes the baseline of the 8 weeks after it
{{ config(materialized='table') }}

-- how many of the 8 weeks before have promotion data in the store
with known_weeks as (
    select a.store_id, a.week_no, count(*) as known_week_count
    from {{ ref('int_store_week_coverage') }} as a
    join {{ ref('int_store_week_coverage') }} as b
        on a.store_id = b.store_id and b.week_no between a.week_no - 8 and a.week_no - 1
    where b.has_promotion_data = 1
    group by a.store_id, a.week_no
),

-- how many of them had the product on promotion
promo_weeks as (
    select a.product_id, a.store_id, a.week_no, count(*) as promo_week_count
    from {{ ref('int_promotions') }} as a
    join {{ ref('int_promotions') }} as b
        on a.product_id = b.product_id and a.store_id = b.store_id
        and b.week_no between a.week_no - 8 and a.week_no - 1
    group by a.product_id, a.store_id, a.week_no
),

-- weekly sales without promotion, only where the store has promotion data
non_promo_sales as (
    select s.product_id, s.store_id, s.week_no, s.sales_value, s.quantity,
        -- discounts are negative, so subtracting adds them back
        s.sales_value - s.retail_disc - s.coupon_match_disc as regular_sales_value
    from {{ ref('int_sales_weekly') }} as s
    join {{ ref('int_store_week_coverage') }} as c
        on s.store_id = c.store_id and s.week_no = c.week_no and c.has_promotion_data = 1
    left join {{ ref('int_promotions') }} as p
        on s.product_id = p.product_id and s.store_id = p.store_id and s.week_no = p.week_no
    where p.product_id is null
),

-- those sales added up over the 8 weeks before
non_promo_totals as (
    select p.product_id, p.store_id, p.week_no, sum(n.sales_value) as sales_value, sum(n.quantity) as quantity,
        sum(n.regular_sales_value) as regular_sales_value
    from {{ ref('int_promotions') }} as p
    join non_promo_sales as n
        on p.product_id = n.product_id and p.store_id = n.store_id
        and n.week_no between p.week_no - 8 and p.week_no - 1
    group by p.product_id, p.store_id, p.week_no
),

-- on promotion but nothing sold is 0, the row stays
joined as (
    select
        p.product_id,
        p.store_id,
        p.week_no,
        coalesce(s.sales_value, 0) as sales_value,
        coalesce(s.quantity, 0) as quantity,
        coalesce(k.known_week_count, 0) - coalesce(w.promo_week_count, 0) as non_promo_week_count,
        coalesce(t.sales_value, 0) as non_promo_sales_value,
        coalesce(t.regular_sales_value, 0) as non_promo_regular_sales_value,
        cast(coalesce(t.quantity, 0) as decimal(18, 2)) as non_promo_quantity
    from {{ ref('int_promotions') }} as p
    left join {{ ref('int_sales_weekly') }} as s
        on p.product_id = s.product_id and p.store_id = s.store_id and p.week_no = s.week_no
    left join known_weeks as k
        on p.store_id = k.store_id and p.week_no = k.week_no
    left join promo_weeks as w
        on p.product_id = w.product_id and p.store_id = w.store_id and p.week_no = w.week_no
    left join non_promo_totals as t
        on p.product_id = t.product_id and p.store_id = t.store_id and p.week_no = t.week_no
)

select
    product_id,
    store_id,
    week_no,
    sales_value,
    quantity,
    non_promo_week_count,
    case when non_promo_week_count >= 4 then 'ok' else 'not_enough_data' end as baseline_status,
    -- total / number of weeks, not avg(): a week with no sales has no row but counts as 0
    case when non_promo_week_count >= 4
        then cast(non_promo_sales_value / non_promo_week_count as decimal(18, 6)) end as baseline_sales_value,
    case when non_promo_week_count >= 4
        then cast(non_promo_regular_sales_value / non_promo_week_count as decimal(18, 6)) end as baseline_regular_sales_value,
    case when non_promo_week_count >= 4
        then cast(non_promo_quantity / non_promo_week_count as decimal(18, 6)) end as baseline_quantity
from joined
