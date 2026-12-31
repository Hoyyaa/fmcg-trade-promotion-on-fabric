-- fails if a store appears twice in the same week
select
    store_id,
    week_no,
    count(*) as row_count
from {{ ref('int_store_week_coverage') }}
group by store_id, week_no
having count(*) > 1
