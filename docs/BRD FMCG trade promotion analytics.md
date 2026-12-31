# BRD: FMCG trade promotion analytics

Dec 22, 2026 · @Đình Hải

An FMCG company runs promotions in grocery stores but doesn’t know which ones really work. This project builds a Power BI report on Microsoft Fabric to help the trade marketing manager decide which promotions to run again and which to stop.

The company is made up. The data is real: [Dunnhumby The Complete Journey](https://www.dunnhumby.com/source-files/), about two years of grocery sales with promotion data.

## Questions to answer

1. How much do sales go up when a product is on promotion?
2. Which works better: display, mailer, or both? And which place in the store and which ad page work best?
3. Which categories, manufacturers and brand types (national or store brand) make money from promotions?
4. Out of the households that got a campaign, who uses coupons, and do they buy again?

These are the starting questions. The DA team will look for other patterns too, so the data keeps every promotion code, discount, basket and household. Rows outside the scope get a flag, they are not deleted.

## Main numbers

| Number | How to calculate it |
| --- | --- |
| Net sales | Sum of `SALES_VALUE` |
| Baseline | Average weekly sales of the same product in the same store, using weeks without promotion in the 8 weeks before. A week with no sales counts as 0. Needs at least 4 such weeks, otherwise it is marked “not enough data” |
| Incremental sales | Sales in the promotion week - baseline. Also done in units, because a price cut lowers the dollar number |
| Uplift % | Total incremental sales / total baseline, not an average of each row’s % |
| Discount % | Store discount / sales at the regular price |
| ROI | (Incremental sales × margin % - promotion cost) / promotion cost |

The data has no promotion cost or margin, so I use my own assumed numbers for both. ROI is only a rough estimate.

## What I will use

- Uplift is calculated for weeks 17 to 101, in the 115 stores that have promotion data. Fuel is not counted.
- In those stores and weeks, a product with no promotion row counts as not on promotion. Anywhere else, I don’t know, so it is marked “unknown”.
- Coupons are only used for question 4. Campaigns overlap, so I can’t tell which campaign a sale came from.
- The data has no real dates, so I set day 1 to 2025-01-22.
- One promotion = one product in one store in one week. The data has no promotion name or ID, so results are compared by place, ad page, category and manufacturer.
- Products on promotion that sold nothing that week are kept. Leaving them out would make promotions look better than they are.
- Incremental sales only cover the promotion week. If shoppers stock up and buy less later, or switch from another product, that is not subtracted.

## What the project needs to do

- Load weeks 1 to 100 once, then add weeks 101 and 102 one at a time without creating duplicates.
- Check each load for missing rows, NULLs and duplicates.
- Show the four answers in one Power BI report, by category, manufacturer, brand type, place, ad page, store and week.
- Give the DA team tables with full detail, down to one product in one basket.
