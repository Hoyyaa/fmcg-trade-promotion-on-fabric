{{ config(materialized='table') }}

select
    display_code,
    display_name
from {{ ref('display_codes') }}
