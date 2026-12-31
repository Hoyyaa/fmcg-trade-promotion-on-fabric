-- fails for each week where a join lost or multiplied rows
select
    coalesce(s.week_no, f.week_no) as week_no,
    s.row_count as stg_rows,
    f.row_count as fct_rows,
    s.sales_value as stg_sales,
    f.sales_value as fct_sales
from (
    select week_no, count(*) as row_count, sum(sales_value) as sales_value
    from {{ ref('stg_transactions') }}
    group by week_no
) as s
full outer join (
    select week_no, count(*) as row_count, sum(sales_value) as sales_value
    from {{ ref('fct_sales') }}
    group by week_no
) as f on s.week_no = f.week_no
where coalesce(s.row_count, 0) <> coalesce(f.row_count, 0)
    or coalesce(s.sales_value, 0) <> coalesce(f.sales_value, 0)
