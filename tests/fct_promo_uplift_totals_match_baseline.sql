-- fails for each week where a join lost or multiplied rows
select
    coalesce(b.week_no, f.week_no) as week_no,
    b.row_count as baseline_rows,
    f.row_count as fct_rows,
    b.sales_value as baseline_sales,
    f.sales_value as fct_sales
from (
    select week_no, count(*) as row_count, sum(sales_value) as sales_value
    from {{ ref('int_promo_baseline') }}
    group by week_no
) as b
full outer join (
    select week_no, count(*) as row_count, sum(sales_value) as sales_value
    from {{ ref('fct_promo_uplift') }}
    group by week_no
) as f on b.week_no = f.week_no
where coalesce(b.row_count, 0) <> coalesce(f.row_count, 0)
    or coalesce(b.sales_value, 0) <> coalesce(f.sales_value, 0)
