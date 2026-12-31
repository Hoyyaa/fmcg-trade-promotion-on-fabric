-- fails for each week where promotion rows were lost or multiplied
select
    coalesce(p.week_no, b.week_no) as week_no,
    p.row_count as promotion_rows,
    b.row_count as baseline_rows
from (
    select week_no, count(*) as row_count
    from {{ ref('int_promotions') }}
    group by week_no
) as p
full outer join (
    select week_no, count(*) as row_count
    from {{ ref('int_promo_baseline') }}
    group by week_no
) as b on p.week_no = b.week_no
where coalesce(p.row_count, 0) <> coalesce(b.row_count, 0)
