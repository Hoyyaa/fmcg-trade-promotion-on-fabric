-- fails for each week where the merge lost or multiplied keys
select
    coalesce(s.week_no, i.week_no) as week_no,
    s.key_count as stg_keys,
    i.row_count as int_rows
from (
    select k.week_no, count(*) as key_count
    from (
        select distinct product_id, store_id, week_no
        from {{ ref('stg_promotions') }}
    ) as k
    group by k.week_no
) as s
full outer join (
    select week_no, count(*) as row_count
    from {{ ref('int_promotions') }}
    group by week_no
) as i on s.week_no = i.week_no
where coalesce(s.key_count, 0) <> coalesce(i.row_count, 0)
