select
    cast(household_key as int) as household_key,
    cast(CAMPAIGN as int) as campaign_id,
    cast(DESCRIPTION as varchar(50)) as campaign_type,
    cast(_load_ts as datetime2(6)) as _loaded_at
from {{ source('bronze', 'campaign_table') }}
