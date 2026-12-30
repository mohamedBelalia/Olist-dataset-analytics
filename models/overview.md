{% docs __overview__ %}

# Olist e-commerce analytics

Documentation of the dbt project that turns the raw Olist files into a tested star schema.
By Mohamed Belalia and Mohamed Elkandali. Code, dashboard and findings are on
[GitHub](https://github.com/mohamedBelalia/Olist-dataset-analytics).

## Business question

> Which categories, regions and sellers generate the marketplace's revenue, and how much
> does delivery quality affect customer satisfaction?

Three axes: **Sales**, **Logistics**, **Satisfaction** (11 KPIs).

## Data

- **Olist** – Brazilian E-Commerce Public Dataset (Kaggle, CC BY-NC-SA 4.0): about 100,000
  orders from 2016 to 2018, 9 CSV files loaded into DuckDB (`source_data` schema) by
  `load_source_data.py`.
- **Enrichments** (seeds): Brazilian states → IBGE regions; public holidays and retail events
  (Black Friday, ...) from the `holidays` library.

## Layers

| Layer | Schema | Materialization | Role |
|---|---|---|---|
| Sources | `source_data` | tables (loaded by Python) | Raw Olist files, unchanged |
| Seeds | `seeds` | tables | External enrichments |
| Staging (`stg_`) | `staging` | views | Cleaning and typing, one model per source |
| Intermediate (`int_`) | `intermediate` | views | Business rules: payments and reviews per order, delivery and validity flags |
| Marts (`fct_`, `dim_`) | `marts` | tables | Star schema read by the dashboard |

## Star schema

Two fact tables sharing five dimensions:

- `fct_order_items` – grain: 1 product of an order (price, freight)
- `fct_orders` – grain: 1 order (payment, delivery time, lateness, review score)
- `dim_date`, `dim_customers`, `dim_sellers`, `dim_products`, `dim_payment_types`

## Navigating this documentation

- **Project** tab (left): models by folder, with their description, columns and tests.
- **Database** tab: the same objects, grouped by DuckDB schema.
- **Lineage graph** (blue button, bottom right): dependencies from the raw sources to the
  star schema.

{% enddocs %}
