# Step 7 – Documentation and lineage (dbt docs)

## Goal

Meet the requirement *"Documentation: descriptions of models and columns, generation of the
documentation and of the dependency graph (lineage) with dbt docs"*.

## What is documented

Descriptions were written layer by layer in steps 2 to 6. This step closes the gaps and
adds a homepage.

| Element | Where | Coverage |
|---|---|---|
| 9 sources (raw tables) | `models/staging/_sources.yml` | 9 / 9, every column |
| 2 seeds | `seeds/_seeds.yml` | 2 / 2, every column + provenance in `meta` |
| 9 staging models | `models/staging/_staging.yml` | 9 / 9, every column |
| 3 intermediate models | `models/intermediate/_intermediate.yml` | 3 / 3, every column |
| 7 marts | `models/marts/_marts.yml` | 7 / 7, every column |
| 5 singular tests | `tests/_tests.yml` | 5 / 5 |
| Homepage | `models/overview.md` | Business question, data, layers, star schema |

**211 columns documented, 0 missing.** This was checked by comparing every column that
exists in DuckDB (`target/catalog.json`) with the descriptions in the `.yml` files
(`target/manifest.json`). The check found 3 undocumented raw columns
(`product_name_lenght`, `product_description_lenght`, `product_photos_qty`), which were added
to `_sources.yml`.

### The homepage (`models/overview.md`)

A `{% docs __overview__ %}` block replaces dbt's default homepage. It presents the business
question, the data and its license, the role of each layer, the star schema, and how to
navigate the site.

## Generate and open the documentation

```powershell
.venv\Scripts\activate
dbt build            # the warehouse must exist for the catalog (column types)
dbt docs generate    # writes target/index.html, manifest.json, catalog.json
dbt docs serve       # opens http://localhost:8080 in the browser
```

`dbt docs serve` keeps running; stop it with `Ctrl + C`. To use another port:
`dbt docs serve --port 8081`.

What the site shows:

- **Project** tab: models by folder (`staging`, `intermediate`, `marts`), seeds and sources;
  for each one its description, columns, tests, and compiled SQL.
- **Database** tab: the same objects grouped by DuckDB schema.
- **Lineage graph**: the blue button at the bottom right of any page.

The `target/` folder is generated and not versioned: anyone who clones the project runs
`dbt docs generate` to rebuild the site.

## Lineage graph

The graph below is built from the dependencies dbt records in `target/manifest.json`
(every `ref()` and `source()`). It is the same graph as in `dbt docs`, as a Mermaid diagram
that GitHub renders.

```mermaid
flowchart LR
    subgraph Sources["source_data (raw Olist)"]
        src_orders[orders]
        src_order_items[order_items]
        src_order_payments[order_payments]
        src_order_reviews[order_reviews]
        src_customers[customers]
        src_sellers[sellers]
        src_products[products]
        src_translation[category_translation]
        src_geolocation[geolocation]
    end

    subgraph Seeds["seeds (enrichments)"]
        seed_state_region
        seed_holidays
    end

    subgraph Staging["staging (views)"]
        stg_orders
        stg_order_items
        stg_payments
        stg_reviews
        stg_customers
        stg_sellers
        stg_products
        stg_category_translation
        stg_geolocation
    end

    subgraph Intermediate["intermediate (views)"]
        int_payments_per_order
        int_reviews_per_order
        int_orders_enriched
    end

    subgraph Marts["marts (tables) – star schema"]
        fct_orders
        fct_order_items
        dim_date
        dim_customers
        dim_sellers
        dim_products
        dim_payment_types
    end

    src_orders --> stg_orders
    src_order_items --> stg_order_items
    src_order_payments --> stg_payments
    src_order_reviews --> stg_reviews
    src_customers --> stg_customers
    src_sellers --> stg_sellers
    src_products --> stg_products
    src_translation --> stg_category_translation
    src_geolocation --> stg_geolocation

    stg_payments --> int_payments_per_order
    stg_reviews --> int_reviews_per_order
    int_payments_per_order --> int_orders_enriched
    int_reviews_per_order --> int_orders_enriched
    stg_orders --> int_orders_enriched
    stg_customers --> int_orders_enriched

    int_orders_enriched --> fct_orders
    int_orders_enriched --> fct_order_items
    stg_order_items --> fct_order_items

    seed_holidays --> dim_date
    stg_orders --> dim_customers
    stg_customers --> dim_customers
    stg_geolocation --> dim_customers
    seed_state_region --> dim_customers
    stg_sellers --> dim_sellers
    stg_geolocation --> dim_sellers
    seed_state_region --> dim_sellers
    stg_products --> dim_products
    stg_category_translation --> dim_products
    stg_payments --> dim_payment_types
```

### Reading the graph

- **Left to right = raw to business-ready.** Each source feeds exactly one staging model;
  the marts never read a source directly.
- **`int_orders_enriched` is the hub**: it gathers orders, customers, consolidated payments
  and reviews, and feeds both fact tables. A change to a business rule (e.g. the definition
  of "late") is made in one place and reaches both facts.
- **The enrichments enter at the marts:** `seed_state_region` feeds the region of
  `dim_customers` and `dim_sellers`; `seed_holidays` feeds `dim_date`.
- **No arrow goes from a dimension to a fact.** The facts compute their foreign keys with the
  same `dbt_utils.generate_surrogate_key` on the same natural key as the dimensions, so they
  can be built in parallel. The link between facts and dimensions is checked by the
  `relationships` tests rather than by a build dependency.

### Screenshot of the dbt docs lineage

![Lineage graph in dbt docs](images/lineage_dbt_docs.png)

*To produce it:* run `dbt docs serve`, click the blue lineage button, and save a screenshot
as `readme/images/lineage_dbt_docs.png`.

## Useful commands

```powershell
dbt docs generate
dbt docs serve
dbt ls --select +fct_orders          # everything fct_orders depends on
dbt ls --select stg_orders+          # everything that depends on stg_orders
dbt build --select +dim_customers    # rebuild dim_customers and all its parents
```
