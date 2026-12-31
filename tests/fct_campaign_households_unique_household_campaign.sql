-- fails if a household appears twice in the same campaign
select
    household_key,
    campaign_id,
    count(*) as row_count
from {{ ref('fct_campaign_households') }}
group by household_key, campaign_id
having count(*) > 1
