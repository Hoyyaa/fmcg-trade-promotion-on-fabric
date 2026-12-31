select
    cast(household_key as int) as household_key,
    cast(AGE_DESC as varchar(50)) as age_desc,
    cast(MARITAL_STATUS_CODE as varchar(50)) as marital_status_code,
    cast(INCOME_DESC as varchar(50)) as income_desc,
    cast(HOMEOWNER_DESC as varchar(50)) as homeowner_desc,
    cast(HH_COMP_DESC as varchar(50)) as hh_comp_desc,
    cast(HOUSEHOLD_SIZE_DESC as varchar(50)) as household_size_desc,
    cast(KID_CATEGORY_DESC as varchar(50)) as kid_category_desc,
    cast(_load_ts as datetime2(6)) as _loaded_at
from {{ source('bronze', 'hh_demographic') }}
