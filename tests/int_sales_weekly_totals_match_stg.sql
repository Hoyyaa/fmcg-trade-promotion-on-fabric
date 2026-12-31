-- fails for each week where sales, units or discounts differ from staging
select
    coalesce(s.week_no, i.week_no) as week_no,
    s.sales_value as stg_sales,
    i.sales_value as int_sales,
    s.quantity as stg_quantity,
    i.quantity as int_quantity,
    s.retail_disc as stg_retail_disc,
    i.retail_disc as int_retail_disc,
    s.coupon_disc as stg_coupon_disc,
    i.coupon_disc as int_coupon_disc,
    s.coupon_match_disc as stg_coupon_match_disc,
    i.coupon_match_disc as int_coupon_match_disc
from (
    select
        week_no,
        sum(sales_value) as sales_value,
        sum(cast(quantity as bigint)) as quantity,
        sum(retail_disc) as retail_disc,
        sum(coupon_disc) as coupon_disc,
        sum(coupon_match_disc) as coupon_match_disc
    from {{ ref('stg_transactions') }}
    group by week_no
) as s
full outer join (
    select
        week_no,
        sum(sales_value) as sales_value,
        sum(quantity) as quantity,
        sum(retail_disc) as retail_disc,
        sum(coupon_disc) as coupon_disc,
        sum(coupon_match_disc) as coupon_match_disc
    from {{ ref('int_sales_weekly') }}
    group by week_no
) as i on s.week_no = i.week_no
where coalesce(s.sales_value, 0) <> coalesce(i.sales_value, 0)
    or coalesce(s.quantity, 0) <> coalesce(i.quantity, 0)
    or coalesce(s.retail_disc, 0) <> coalesce(i.retail_disc, 0)
    or coalesce(s.coupon_disc, 0) <> coalesce(i.coupon_disc, 0)
    or coalesce(s.coupon_match_disc, 0) <> coalesce(i.coupon_match_disc, 0)
