# BRD: FMCG trade promotion analytics

Dec 22, 2026 · @Đình Hải

An FMCG company runs promotions in grocery stores but doesn’t know which ones really work. This project builds a Power BI report on Microsoft Fabric to help the trade marketing manager decide which promotions to run again and which to stop.

The company is made up. The data is real: [Dunnhumby The Complete Journey](https://claude.ai/artifact/Y9JL2mzspM5u3ZhzbjDJU9), about two years of grocery sales with promotion data.

## Questions to answer

1. How much do sales go up when a product is on promotion?
2. Which works better: display, mailer, or both?
3. Which brands and categories make money from promotions?
4. Who uses coupons, and do they buy again?

## Main numbers

| Number | How to calculate it |
| --- | --- |
| Net sales | Sum of `SALES_VALUE` |
| Baseline | Average weekly sales of the same product in the same store, using weeks without promotion in the 8 weeks before. A week with no sales counts as 0 |
| Incremental sales | Sales in the promotion week - baseline |
| Uplift % | Incremental sales / baseline |
| ROI | (Incremental sales × margin % - promotion cost) / promotion cost |

The data has no promotion cost or margin, so I use my own assumed numbers for both. ROI is only a rough estimate.

## What I will use

- Uplift is calculated for weeks 17 to 101, in the 115 stores that have promotion data. Fuel is left out.
- In those stores and weeks, a product with no promotion row counts as not on promotion. Anywhere else, I don’t know, so it is marked “unknown”.
- Coupons are only used for question 4. Campaigns overlap, so I can’t tell which campaign a sale came from.
- The data has no real dates, so I set day 1 to 2025-01-22.

## What the project needs to do

- Load weeks 1 to 100 once, then add weeks 101 and 102 one at a time without creating duplicates.
- Check each load for missing rows, NULLs and duplicates.
- Show the four answers in one Power BI report, by brand, category, store and week.
