{{ config(materialized='table') }}

select
    mailer_code,
    mailer_name
from {{ ref('mailer_codes') }}
