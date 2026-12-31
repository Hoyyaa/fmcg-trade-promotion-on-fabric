select
    cast(PRODUCT_ID as int) as product_id,
    cast(MANUFACTURER as int) as manufacturer,
    cast(DEPARTMENT as varchar(50)) as department,
    cast(BRAND as varchar(50)) as brand,
    cast(COMMODITY_DESC as varchar(50)) as commodity_desc,
    cast(SUB_COMMODITY_DESC as varchar(50)) as sub_commodity_desc,
    cast(CURR_SIZE_OF_PRODUCT as varchar(50)) as curr_size_of_product,
    cast(_load_ts as datetime2(6)) as _loaded_at
from {{ source('bronze', 'product') }}
