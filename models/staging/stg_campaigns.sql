select
    cast(CAMPAIGN as int) as campaign_id,
    cast(DESCRIPTION as varchar(50)) as campaign_type,
    cast(START_DAY as int) as start_day,
    cast(END_DAY as int) as end_day,
    dateadd(day, cast(START_DAY as int) - 1, cast('{{ var("day_1_date") }}' as date)) as start_date,
    dateadd(day, cast(END_DAY as int) - 1, cast('{{ var("day_1_date") }}' as date)) as end_date,
    cast(_load_ts as datetime2(6)) as _loaded_at
from {{ source('bronze', 'campaign_desc') }}
