{{ config(materialized='table') }}

select
    week_no,
    min(sale_date) as week_start_date,
    max(sale_date) as week_end_date,
    -- a week can cross two months, it belongs to the month it starts in
    min(month_start_date) as month_start_date,
    -- promotion data covers weeks 9 to 101, and the baseline needs the 8 weeks before
    case when week_no between 17 and 101 then 1 else 0 end as is_uplift_week
from {{ ref('dim_date') }}
group by week_no
