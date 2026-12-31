{{ config(materialized='table') }}

-- every household used by a fact table, because only 801 have demographics
with households as (
    select household_key from {{ ref('stg_transactions') }}
    union
    select household_key from {{ ref('stg_campaign_households') }}
    union
    select household_key from {{ ref('stg_coupon_redemptions') }}
)

select
    t.household_key,
    coalesce(h.age_desc, 'Unknown') as age_desc,
    coalesce(h.marital_status_code, 'Unknown') as marital_status_code,
    coalesce(h.income_desc, 'Unknown') as income_desc,
    coalesce(h.homeowner_desc, 'Unknown') as homeowner_desc,
    coalesce(h.hh_comp_desc, 'Unknown') as hh_comp_desc,
    coalesce(h.household_size_desc, 'Unknown') as household_size_desc,
    coalesce(h.kid_category_desc, 'Unknown') as kid_category_desc,
    case when h.household_key is not null then 1 else 0 end as has_demographics
from households as t
left join {{ ref('stg_households') }} as h on t.household_key = h.household_key
