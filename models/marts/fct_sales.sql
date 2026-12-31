{{ config(materialized='table') }}

select
    t.basket_id,
    t.product_id,
    t.household_key,
    t.store_id,
    t.trans_day as day_no,
    t.week_no,
    t.trans_time,
    t.quantity,
    t.sales_value,
    t.retail_disc,
    t.coupon_disc,
    t.coupon_match_disc,
    -- no promotion row means "no_promo" only when the store has promotion data that week
    case
        when p.product_id is not null then 'promo'
        when c.has_promotion_data = 1 then 'no_promo'
        else 'unknown'
    end as promo_status,
    -- NULL when unknown, because '0' and 0 mean "no display" or "not in the ad"
    case when c.has_promotion_data = 1 then coalesce(p.display_code, '0') end as display_code,
    case when c.has_promotion_data = 1 then coalesce(p.mailer_code, '0') end as mailer_code,
    case when c.has_promotion_data = 1 then coalesce(p.has_display, 0) end as has_display,
    case when c.has_promotion_data = 1 then coalesce(p.has_mailer, 0) end as has_mailer,
    case when t.quantity = 0 then 1 else 0 end as is_zero_quantity,
    case when t.sales_value = 0 and t.quantity <> 0 then 1 else 0 end as is_zero_sales,
    case when t.retail_disc > 0 then 1 else 0 end as is_positive_retail_disc
from {{ ref('stg_transactions') }} as t
left join {{ ref('int_store_week_coverage') }} as c
    on t.store_id = c.store_id and t.week_no = c.week_no
left join {{ ref('int_promotions') }} as p
    on t.product_id = p.product_id and t.store_id = p.store_id and t.week_no = p.week_no
