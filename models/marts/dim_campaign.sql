{{ config(materialized='table') }}

select
    campaign_id,
    campaign_type,
    start_day,
    end_day,
    start_date,
    end_date
from {{ ref('stg_campaigns') }}
