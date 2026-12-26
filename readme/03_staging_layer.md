# Step 3 – Staging layer (cleaning and typing)

## Goal

Meet the requirement *"layered organization: **staging** (cleaning and typing)"* and apply
the cleaning choices that Livrable 2 (section 4) assigns to the staging layer.

**Rule followed:** one staging model per source table, with no joins between tables. A
staging model only cleans **its own** table: types, names, invalid values. Business rules
(deduplication, consolidation per order, delay calculation) belong to the intermediate layer
(step 4).

All staging models are **views** in the `staging` schema. They store no data and always
reflect the current state of `source_data`.

## Files

```
models/staging/
├── _sources.yml                  # step 2
├── _staging.yml                  # descriptions + tests of the 9 models
├── stg_orders.sql
├── stg_order_items.sql
├── stg_payments.sql
├── stg_reviews.sql
├── stg_customers.sql
├── stg_sellers.sql
├── stg_products.sql
├── stg_category_translation.sql
└── stg_geolocation.sql
```

## What each model does

| Model | Source | Rows | Cleaning and typing |
|---|---|---|---|
| `stg_orders` | orders | 99,441 | Dates cast to `timestamp`, status in lower case. **All statuses kept** (canceled/unavailable are flagged in step 4, not deleted). |
| `stg_order_items` | order items | 112,650 | `price` and `freight_value` cast to `decimal(10,2)` (money must not be stored as float). |
| `stg_payments` | payments | 103,886 | Amount as `decimal(10,2)`, installments as integer. |
| `stg_reviews` | reviews | 99,224 | Score as integer, empty comments → `null`. **Not deduplicated here** (step 4). |
| `stg_customers` | customers | 99,441 | Zip code kept as text (leading zeros), city in lower case, state in upper case. |
| `stg_sellers` | sellers | 3,095 | Same as customers, plus **cleaning of 17 malformed city names** (see below). |
| `stg_products` | products | 32,951 | **Missing category → `unknown`** (610), column name typos fixed, **weight 0 → null**, `product_volume_cm3` computed. |
| `stg_category_translation` | translation | 74 | **2 missing translations added**, plus `unknown`. |
| `stg_geolocation` | geolocation | 19,010 | **One row per zip prefix**, **points outside Brazil removed**, coordinates averaged. |

## Cleaning choices from Livrable 2 (section 4)

| Problem (Livrable 2) | Volume | Choice | Model |
|---|---|---|---|
| Duplicated geolocation | 1,000,163 rows for 19,015 prefixes | Average of the coordinates per zip prefix | `stg_geolocation` |
| Products without category | 610 (1.9 %) | Category `unknown` | `stg_products` |
| Untranslated categories | 2 | Translation added: `pc_gamer` → `pc_gamer`, `portateis_cozinha_e_preparadores_de_alimentos` → `portable_kitchen_food_preparers` | `stg_category_translation` |

`unknown` is also added to the translation table, so **every product has an English
category** (tested with a `relationships` test from `stg_products` to
`stg_category_translation`).

## Additional cleaning found while building this layer

These issues are not in Livrable 2; we found them while profiling the data for this step.

| Problem | Volume | Choice | Why |
|---|---|---|---|
| Geolocation points **outside Brazil** | 42 rows (5 prefixes have only such points) | Removed before averaging (bounding box: lat −33.75 to 5.27, lng −73.99 to −34.79) | A single wrong point would shift the average and put a city in the ocean on a map. 19,015 → 19,010 prefixes. |
| Malformed seller cities | 17 sellers | Text after `/` removed (`sao paulo / sao paulo` → `sao paulo`, `sbc/sp` → `sbc`); e-mail or zip code in the city field → `null` (2 sellers) | Cleaner city labels in `dim_sellers` |
| Product weight = 0 g | 4 products | → `null` | A weight of 0 g is impossible and would distort averages. 6 products now have no weight (2 were already missing). |
| Typos in raw column names | 2 columns | `product_name_lenght` → `product_name_length`, `product_description_lenght` → `product_description_length` | Readability |
| Empty review comments | 9 | `''` → `null` | An empty comment means no comment |

### Known anomalies kept as they are

- **166 orders** have `order_delivered_carrier_date` before the purchase date. This date is
  not used by any KPI, so it is documented but not corrected.
- **2 payments** have 0 installments and **9 payments** have an amount of 0 (vouchers).
  They are kept and consolidated per order in step 4.
- **No order is delivered before its purchase date** (0 rows). The business test planned in
  step 6 therefore passes on the current data.

## Tests (`_staging.yml`)

Every model and column has a description. Tests added:

| Type | Where |
|---|---|
| `unique` + `not_null` on the primary key | orders, customers, sellers, products, category translation, geolocation |
| Unique key combination | order items `(order_id, order_item_id)`, payments `(order_id, payment_sequential)` |
| `relationships` | items → orders / products / sellers; payments, reviews → orders; orders → customers; products → translation; customer and seller states → `seed_state_region` |
| `accepted_values` | `order_status`, `payment_type`, `review_score` (1 to 5) |
| `dbt_utils.accepted_range` | `price`, `freight_value`, `payment_value` ≥ 0; latitude and longitude inside Brazil |

## How to reproduce

```powershell
.venv\Scripts\activate
dbt build        # seeds + staging models + all tests, in dependency order
```

Result: `PASS=92 WARN=0 ERROR=0` (2 seeds, 9 views, 81 tests).

To run only this layer: `dbt build --select staging`.
