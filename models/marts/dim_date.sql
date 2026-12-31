{{ config(materialized='table') }}

select
    day_no,
    sale_date,
    -- from the source: week 1 has only 5 days, so (day_no - 1) / 7 + 1 is wrong
    week_no,
    min(sale_date) over (partition by week_no) as week_start_date,
    datefromparts(year(sale_date), month(sale_date), 1) as month_start_date
from (
    -- sale_date already uses the var day_1_date
    select distinct trans_day as day_no, sale_date, week_no
    from {{ ref('stg_transactions') }}
) as d
