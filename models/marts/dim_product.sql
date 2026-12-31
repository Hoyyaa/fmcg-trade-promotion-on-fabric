{{ config(materialized='table') }}

select
    product_id,
    manufacturer,
    -- blank in the source is a space, not NULL
    coalesce(nullif(trim(department), ''), 'Unknown') as department,
    coalesce(nullif(trim(commodity_desc), ''), 'Unknown') as commodity_desc,
    coalesce(nullif(trim(sub_commodity_desc), ''), 'Unknown') as sub_commodity_desc,
    brand,
    curr_size_of_product,
    -- not by department: MISC SALES TRAN also has gift cards and supplies
    case when sub_commodity_desc = 'GASOLINE-REG UNLEADED' then 1 else 0 end as is_fuel
from {{ ref('stg_products') }}
