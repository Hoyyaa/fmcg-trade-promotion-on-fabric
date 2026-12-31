-- fails if a redemption has no matching household and campaign, or is counted twice
select
    h.redemption_count,
    r.row_count
from (
    select coalesce(sum(redemption_count), 0) as redemption_count
    from {{ ref('fct_campaign_households') }}
) as h
cross join (
    select count(*) as row_count
    from {{ ref('fct_coupon_redemptions') }}
) as r
where h.redemption_count <> r.row_count
