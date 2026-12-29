-- fails for each week where Silver and Bronze do not have the same number of rows
select
    coalesce(b.week_no, s.week_no) as week_no,
    b.row_count as bronze_rows,
    s.row_count as silver_rows
from (
    select WEEK_NO as week_no, count(*) as row_count
    from {{ source('bronze', 'transaction_data') }}
    group by WEEK_NO
) as b
full outer join (
    select week_no, count(*) as row_count
    from {{ ref('stg_transactions') }}
    group by week_no
) as s on b.week_no = s.week_no
where coalesce(b.row_count, 0) <> coalesce(s.row_count, 0)
