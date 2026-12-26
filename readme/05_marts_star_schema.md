# Step 5 – Marts layer (star schema)

## Goal

Meet the requirement *"**marts** (fact and dimension tables of the star schema)"* by
building **exactly the model designed in Livrable 2 (section 3, Figure 1)**: two fact tables
sharing five dimensions (a constellation schema).

Marts are **tables** (not views) in the `marts` schema: the dashboard reads them directly, so
they are computed once by `dbt build` instead of on every query.

## Files

```
models/marts/
├── _marts.yml              # descriptions + tests
├── dim_date.sql
├── dim_customers.sql
├── dim_sellers.sql
├── dim_products.sql
├── dim_payment_types.sql
├── fct_orders.sql
└── fct_order_items.sql
```

## The schema

```
                         dim_date (role-playing: purchase / delivery / estimated)
                          │                         │
dim_products ──┐          │                         │
               ├── fct_order_items ── order_id ── fct_orders ──── dim_payment_types
dim_sellers  ──┘          │                         │
                          └────── dim_customers ────┘
```

| Table | Grain | Rows | Source |
|---|---|---|---|
| `fct_order_items` | 1 product of an order | 112,650 | `stg_order_items` + `int_orders_enriched` |
| `fct_orders` | 1 order | 99,441 | `int_orders_enriched` |
| `dim_date` | 1 day (2016-01-01 → 2018-12-31) | 1,096 | `dbt_utils.date_spine` + `seed_holidays` |
| `dim_customers` | 1 real customer (`customer_unique_id`) | 96,096 | `stg_customers` + `seed_state_region` + `stg_geolocation` |
| `dim_sellers` | 1 seller | 3,095 | `stg_sellers` + `seed_state_region` + `stg_geolocation` |
| `dim_products` | 1 product | 32,951 | `stg_products` + `stg_category_translation` |
| `dim_payment_types` | 1 payment type | 5 | `stg_payments` |

### Why two fact tables (Livrable 2)

Price and category belong to each **product line**, while delivery, payment and review
belong to the **whole order**. Putting the review score on every line would count it 3 times
for an order of 3 products and distort the average score. The two facts share `order_id` and
the conformed dimensions `dim_date` and `dim_customers`.

## Keys

| Key | How it is built |
|---|---|
| `customer_key`, `seller_key`, `product_key`, `payment_type_key` | **Surrogate keys** with `dbt_utils.generate_surrogate_key` (MD5 hash of the natural key), as stated in Livrable 2 |
| `date_key` | Integer **YYYYMMDD** (e.g. `20171124`): readable and sortable |
| `order_id`, `order_item_id`, `order_status` | **Degenerate dimensions**, kept in the facts |

The fact tables compute the surrogate keys with the same macro on the same natural key, so
they match the dimension keys (checked by the `relationships` tests).

## Hierarchies

| Dimension | Hierarchy | Columns |
|---|---|---|
| `dim_date` | day → month → quarter → year | `date`, `month` / `month_name` / `year_month`, `quarter` / `quarter_name`, `year` |
| `dim_customers` | city → state → region | `customer_city`, `customer_state` / `customer_state_name`, `customer_region` |
| `dim_sellers` | city → state → region | `seller_city`, `seller_state` / `seller_state_name`, `seller_region` |
| `dim_products` | product → category | `product_id`, `product_category_name_english` |

No snowflake: the region is stored directly in `dim_customers` and `dim_sellers`
(Livrable 2, section 3).

## Modeling choices

- **`dim_customers`: one row per real customer.** The raw data creates a new `customer_id`
  for each order (99,441 ids for 96,096 people). Grouping by `customer_unique_id` makes
  KPI 5 (repeat customers) possible. **250 customers** ordered from several addresses; the
  address of their **most recent order** is kept.
- **`dim_date` covers whole years (2016–2018)**, so every purchase, delivery and estimated
  date has a matching row, and charts start on January 1st.
- **Role-playing `dim_date`:** `fct_orders` has 3 date keys (purchase, delivery,
  estimated delivery), all pointing to the same `dim_date`.
- **Coordinates:** 269 customers and 7 sellers have a zip prefix that is not in the
  geolocation file; their coordinates are `null`. They still have a city, state and region.

## Columns added to the Livrable 2 schema

Everything in Livrable 2 Figure 1 is implemented. These columns were added, each for a
specific KPI:

| Table | Added column | Why |
|---|---|---|
| `fct_orders` | `is_valid_order` | Livrable 2: canceled/unavailable orders are *"excluded from sales KPIs, status kept"*. The flag implements that rule without deleting rows. |
| `fct_orders` | `is_delivered` | Livrable 2: delay KPIs are computed *"on delivered orders only"*. |
| `fct_orders` | `delay_vs_estimate_days` | Shows how late an order is, not only whether it is late. |
| `fct_order_items` | `order_status`, `is_valid_order` | Revenue (KPI 1) must exclude canceled/unavailable orders: the line needs the order's status. |
| `fct_order_items` | `payment_type_key` | KPI 3 (average basket **by payment type**) is computed on line revenue, so the line needs the order's payment type. |
| `dim_date` | `is_weekend`, `year_month`, `quarter_name`, `holiday_name`, ... | Labels for the dashboard. |
| `dim_customers`, `dim_sellers` | `*_state_name` | Full state name for the dashboard. |
| `dim_payment_types` | `payment_type_label` | Readable label (`Credit card` instead of `credit_card`). |

Copying order-level attributes (status, payment type) onto line facts is a standard practice
in dimensional modeling (Kimball: *"header-level dimensions on line-item facts"*). It
lets each fact table answer its KPIs without joining the other fact table.

## Tests (`_marts.yml`)

| Requirement of the assignment | Test |
|---|---|
| **Uniqueness and non-nullity of keys** | `unique` + `not_null` on every dimension key and natural key; `fct_orders.order_id`; `(order_id, order_item_id)` in `fct_order_items` |
| **Relationships between facts and dimensions** | `relationships` from **every foreign key** of both facts to its dimension (10 tests), plus `fct_order_items.order_id` → `fct_orders` |
| No rows lost or duplicated | `dbt_utils.equal_rowcount`: `fct_orders` = `stg_orders`, `fct_order_items` = `stg_order_items` |
| Complete enrichment | `customer_region`, `seller_region` not null and in the 5 IBGE regions; every product has an English category |

The business test required by the assignment comes in step 6.

## First KPI results (computed from the marts)

| KPI (Livrable 2) | Result |
|---|---|
| 1 – Revenue (valid orders) | **13,494,400.74 BRL** |
| 3 – Average basket | **137.42 BRL** |
| 1 – Revenue by region | Sudeste 65.4 %, Sul 14.4 %, Nordeste 11.4 %, Centro-Oeste 6.4 %, Norte 2.5 % |
| 1 – Top categories | health_beauty, watches_gifts, bed_bath_table |
| 4 – Seasonality | **Black Friday 2017 (24/11): 152,654 BRL in one day**, about 9× an average 2017 day (16,921 BRL) |
| 5 – Repeat customers | **3.04 %** |
| 7 – Late rate by region | Nordeste 12.7 %, Norte 8.6 %, Centro-Oeste 6.5 %, Sudeste 6.1 %, Sul 5.9 % |
| 6 – Delivery time by region | Norte 22.5 days, Nordeste 19.9 days, Sudeste 10.7 days |
| 8 – Freight share | **16.6 %** of the price |
| 10 – Negative reviews (score ≤ 2) | **14.7 %** |

## How to reproduce

```powershell
.venv\Scripts\activate
dbt build                     # everything: seeds, staging, intermediate, marts + tests
dbt build --select marts      # only this layer
```

Result: `PASS=180 WARN=0 ERROR=0`.

The warehouse now contains:

| Schema | Objects |
|---|---|
| `source_data` | 9 raw tables |
| `seeds` | 2 tables |
| `staging` | 9 views |
| `intermediate` | 3 views |
| `marts` | 7 tables (the star schema) |
