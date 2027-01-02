-- fails if only one of the two baseline columns is NULL
select
    product_id,
    store_id,
    week_no,
    baseline_sales_value,
    baseline_regular_sales_value
from {{ ref('fct_promo_uplift') }}
where (baseline_sales_value is null and baseline_regular_sales_value is not null)
    or (baseline_sales_value is not null and baseline_regular_sales_value is null)
