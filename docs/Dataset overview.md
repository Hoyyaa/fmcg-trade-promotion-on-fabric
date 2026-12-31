# Dataset overview: Dunnhumby The Complete Journey

Dec 22, 2026 · @Đình Hải

The Complete Journey is two years of grocery purchases by [2,500 households](https://www.dunnhumby.com/source-files/) at one retailer, plus the promotions, campaigns and coupons around them. We use it to measure how much promotions increase sales. It has no cost data, so ROI needs assumed costs.

## The 8 files

| File | One row is | Key | Rows |
| --- | --- | --- | --- |
| `transaction_data` | One product in one basket | `BASKET_ID` + `PRODUCT_ID` | 2,595,732 |
| `causal_data` | One product in one store in one week, with its promotion codes | `PRODUCT_ID` + `STORE_ID` + `WEEK_NO` (has repeats) | 36,786,524 |
| `product` | One product | `PRODUCT_ID` | 92,353 |
| `hh_demographic` | One household with known demographics | `household_key` | 801 |
| `campaign_table` | One household in one campaign | `household_key` + `CAMPAIGN` | 7,208 |
| `campaign_desc` | One campaign with its dates | `CAMPAIGN` | 30 |
| `coupon` | One coupon and one product it applies to | `COUPON_UPC` + `PRODUCT_ID` + `CAMPAIGN` (has repeats) | 124,548 |
| `coupon_redempt` | One coupon used by one household on one day | `household_key` + `DAY` + `COUPON_UPC` + `CAMPAIGN` | 2,318 |

## How the files join

![Diagram: Sales, promotions and coupons all meet at the product (8 files and the columns that join them)](images/chart-82e367928ff302fb.png)

+ hh\_demographic · 1 household · 801 rows
+ campaign\_table · 1 household, 1 campaign · 7,208 rows
+ campaign\_desc · 1 campaign · 30 rows
+ transaction\_data · 1 product in 1 basket · 2,595,732 rows
+ coupon\_redempt · 1 coupon redeemed · 2,318 rows
+ coupon · 1 coupon, 1 product · 124,548 rows
+ causal\_data · 1 product, store, week · 36,786,524 rows
+ product · 1 product · 92,353 rows
+ transaction\_data → hh\_demographic: household\_key
+ campaign\_table → hh\_demographic: household\_key
+ campaign\_table → campaign\_desc: CAMPAIGN
+ coupon\_redempt → campaign\_table: household\_key · + CAMPAIGN
+ coupon\_redempt → coupon: COUPON\_UPC · + CAMPAIGN
+ coupon → campaign\_desc: CAMPAIGN
+ coupon → product: PRODUCT\_ID
+ transaction\_data → causal\_data: PRODUCT\_ID · + STORE\_ID · + WEEK\_NO
+ transaction\_data → product: PRODUCT\_ID (sales)
+ causal\_data → product: PRODUCT\_ID (promotions)

Each arrow points to the file you look things up in, and its label is the join key. Two joins need care:

- **Sales to promotions:** use a LEFT JOIN on all three columns, after removing the repeated keys in `causal_data`. An INNER JOIN would drop every sale that was not on promotion.
- **Redemptions to products:** one coupon can cover many products, so joining `coupon_redempt` to `coupon` multiplies rows. Count redemptions before that join.

## Main columns

| Column | Meaning |
| --- | --- |
| `DAY`, `WEEK_NO` | Day 1 to 711 and week 1 to 102. There are no calendar dates |
| `QUANTITY` | Units bought. Not an item count for fuel |
| `SALES_VALUE` | Dollars the retailer receives |
| `RETAIL_DISC` | Loyalty-card discount |
| `COUPON_DISC` | Manufacturer coupon |
| `COUPON_MATCH_DISC` | Extra discount when the retailer matches the coupon |
| `display`, `mailer` | Promotion codes: place in the store, and place in the printed ad |
| `DEPARTMENT`, `COMMODITY_DESC`, `SUB_COMMODITY_DESC` | Product groups, from broad to narrow |
| `BRAND` | National brand or the retailer’s own brand |
| `AGE_DESC`, `MARITAL_STATUS_CODE`, `INCOME_DESC`, `HOMEOWNER_DESC`, `HH_COMP_DESC`, `HOUSEHOLD_SIZE_DESC`, `KID_CATEGORY_DESC` | Household details, in order: age group, marital status, income band, home ownership, household make-up, household size, number of children |

## Revenue and price

Discounts are stored as negative numbers, so subtracting one adds it back.

| You want | Formula |
| --- | --- |
| Retailer revenue | `SALES_VALUE` |
| What the shopper paid | `SALES_VALUE + COUPON_DISC` |
| Regular unit price | `(SALES_VALUE - RETAIL_DISC - COUPON_MATCH_DISC) / QUANTITY` |
| Unit price with loyalty card | `(SALES_VALUE - COUPON_MATCH_DISC) / QUANTITY` |

Example: 2 items, `SALES_VALUE` 3.34, `RETAIL_DISC` -0.36. The regular price is (3.34 + 0.36) / 2 = $1.85, and the loyalty price is 3.34 / 2 = $1.67. The [user guide](https://github.com/bradleyboehmke/completejourney/blob/master/vignettes/completejourney.Rmd) seems to swap the names of the last two formulas, so this page follows its worked example.

## Promotion codes

- **`display`:** 0 none, 1 store front, 2 store rear, 3 front end cap, 4 mid-aisle end cap, 5 rear end cap, 6 side-aisle end cap, 7 in-aisle, 9 secondary location, A in-shelf. An end cap is the shelf at the end of an aisle.
- **`mailer`:** 0 none, A interior page, C interior line item, D front page, F back page, H wrap front, J wrap interior coupon, L wrap back, P interior page coupon, X free on interior page, Z free on front, back or wrap. The wrap is the ad’s outer cover.

Read both columns as text. The letter A has a different meaning in each. ([Code list](https://github.com/bradleyboehmke/completejourney/blob/master/R/promotions.R))

## Time and coverage

- **Partial weeks:** week 1 has 5 days and week 102 has 6.
- **Promotion data:** weeks 9 to 101 and 115 stores only, but those stores hold 98.5% of sales.
- **Growing panel:** 88 households in week 1, 1,309 in week 16. Early sales growth is mostly new households joining.
- **Campaigns:** 30 campaigns from day 224 to 719, and each overlaps at least one other. Dates alone cannot link a sale to one campaign.
- **Demographics:** only 801 of 2,500 households (32%), so use a LEFT JOIN.

## Data issues and how to handle them

| ID | Issue | Size | Handling |
| --- | --- | --- | --- |
| DQ-01 | `causal_data` repeats a key with different promotion codes | 15,245 keys | Keep every source row in staging, merge into one row per key in the intermediate step |
| DQ-02 | Fuel and miscellaneous lines have a huge `QUANTITY` | 23,135 lines above 100 units, about 7.5% of sales | Flag fuel only, with `dim_product.is_fuel` (Gold), and exclude it from uplift |
| DQ-03 | Sales in weeks or stores without promotion data | 109,175 lines, $340,318 or 4.22% of sales | Label “unknown”, not “no promotion” (proposed) |
| DQ-04 | `QUANTITY` is 0 | 14,466 lines | Flag in `fct_sales` (Gold), unit price = NULL |
| DQ-05 | `SALES_VALUE` is 0 but quantity is not | 4,451 lines | Flag in `fct_sales` (Gold), keep |
| DQ-06 | `RETAIL_DISC` is positive | 10 lines, plus 26 with float noise near 0 that becomes 0 in staging | Flag in `fct_sales` (Gold), keep |
| DQ-07 | `DEPARTMENT`, `COMMODITY_DESC` and `SUB_COMMODITY_DESC` are blank | 15 products | Keep blank in staging, set to “Unknown” in `dim_product` (Gold) |
| DQ-08 | Identical rows in `coupon` | 1,824 keys | Remove duplicates |

**DQ-03 in detail.** Most of the gap comes from weeks without promotion data (2.70% of sales), then from the 467 stores without it (1.45%). Those stores are tiny: median sales of $60 each, against $65,691 for the 115 covered stores. A few covered stores also miss some weeks (87 lines), so check coverage by store and week, not with a store list. Why this data is missing is unknown (to confirm with the client).

## Still open

- [ ] Confirm the DQ-03 rule
- [ ] Confirm the uplift scope: weeks 17 to 101, 115 stores, no fuel (proposed)
- [ ] Confirm the calendar: DAY 1 = Wednesday 2025-01-22 (proposed)
- [x] Check the Kaggle copy of `hh_demographic`: column names as listed above, 801 rows, and the same `household_key` values as the official file
- [x] Check the five smaller files for NULLs

**Sources.** The files come from the official dunnhumby download, except `hh_demographic`, which is a copy from Kaggle. The official version hides five of its column names as `classification_1` to `classification_5`. The names above come from a [published file listing](https://github.com/dataseer-carl/data-lake/wiki/The-Complete-Journey).

Row counts and issues come from our DuckDB profiling of the official files on 22 December 2026. Column meanings come from the user guide linked above (R package version).
