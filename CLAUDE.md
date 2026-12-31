# FMCG Trade Promotion on Fabric

FMCG promotion analytics on Microsoft Fabric, using the real Dunnhumby The Complete Journey data (2,500 households, 102 weeks). The end users are the trade marketing manager (Power BI) and the DA team (their own queries to find patterns).

## Read first
- `docs/model-design.md`: every model, what one row is, build order. Read it before writing a new model.
- `docs/BRD FMCG trade promotion analytics.md`: business questions, KPI formulas, scope.
- `docs/Dataset overview.md`: column meanings, keys, data issues DQ-01 to DQ-08.

If the code and the docs disagree, tell me. Don't pick one yourself.

## Architecture
CSV → `lh_bronze` (PySpark) → `wh_fmcg.silver` → `wh_fmcg.gold` (dbt-fabric) → Power BI.

- **Bronze**: lakehouse `lh_bronze`, schema `dbo`. Every column is text, except `WEEK_NO` (int). `_load_ts` is the load time, renamed to `_loaded_at` in Silver. Reloading a week replaces the whole week. dbt only reads it.
- **Silver and Gold**: warehouse `wh_fmcg`, built with dbt.

| Folder | Prefix | Schema | Role | Materialized |
| --- | --- | --- | --- | --- |
| `models/staging` | `stg_` | `silver` | one model per source table, only renames and casts | large tables: incremental, small tables: view |
| `models/intermediate` | `int_` | `silver` | merges, joins, calculations | see `docs/model-design.md`, ask if it's not clear |
| `models/marts` | `fct_`, `dim_`, `bridge_` | `gold` | star schema for Power BI and the DA team | table |
| `seeds` | | | small hand-made tables: promotion code meanings, assumed costs | |

## Most important rule: don't lose detail
- Staging keeps every business column and every row of the source. The only exception: `coupon` drops rows that are fully identical.
- Data outside the scope (fuel, weeks 1-16, stores without promotion data) gets a flag. Don't filter it out.
- Flags like `has_display` are extra columns. They don't replace the original `display_code`.
- Ask me before dropping a column, dropping rows or merging data in any way that is not in `docs/model-design.md`.

## dbt conventions
- Use `models/staging/stg_transactions.sql` as the example for incremental models: `delete+insert` by `week_no`, `on_schema_change='fail'`, and take the whole week when its `_load_ts` is newer than the last run.
- Read tables with `source()` and `ref()`, never hard-coded names.
- Fabric is case-sensitive: write Bronze columns exactly as in the source (`BASKET_ID`, `household_key`), and Silver and Gold columns in `snake_case`.
- Use `decimal` for money, never `float`. Cast text to money with the `to_money` macro.
- Write T-SQL that runs on Fabric Warehouse, no Postgres or Snowflake syntax.
- Get real dates from the `day_1_date` variable in `dbt_project.yml`, don't hard-code them.

## Tests
- Every model needs a description, `not_null` on its key columns and a test for duplicate keys. `stg_promotions` is the exception: the source repeats some keys, so don't test it for duplicates.
- Tables loaded by week: the row count of each week must match Bronze.
- `fct_sales`: row count and total sales must match `stg_transactions`, to catch joins that multiply rows.
- Files in `tests/` must not start with `with` (the Fabric adapter breaks on it). Use subqueries.
- When a test fails, find the cause. Don't loosen or delete the test to make it pass.

## Easy to get wrong
- Baseline = total sales in the weeks without promotion / number of weeks without promotion, over the previous 8 weeks. Weeks with no sales have no row, so don't use `AVG`. With fewer than 4 such weeks, leave it NULL and record why.
- A product on promotion that sold nothing still needs a row, with sales 0.
- Uplift % = total incremental sales / total baseline, calculated in Power BI. Never average the % of each row.
- No promotion data means "unknown", which is not the same as "no promotion".
- Discount columns are negative in the source.
- `BRAND` only has National and Private. Use `MANUFACTURER` to compare companies.

## How to work with me
- One model at a time. Keep it short and add nothing I didn't ask for. Short comments in English, only to explain why.
- After writing, explain the important parts briefly in Vietnamese, so I understand them and can explain them in an interview.
- Ask before running `dbt run`, `dbt build` or `--full-refresh`, and before any commit or push.
- If something hasn't been run, say so. Don't call it done.
- Commit messages look like `feat(staging): add stg_promotions model`.
- This repo is public: never commit data, tokens or `profiles.yml`.

## Common commands
Run from the repo root, in WSL:

```bash
dbt debug                                    # check the connection
dbt build -s stg_promotions                  # run and test one model
dbt build -s stg_promotions+                 # also run the models after it
dbt build -s stg_promotions --full-refresh   # rebuild from scratch, use when columns change
```
