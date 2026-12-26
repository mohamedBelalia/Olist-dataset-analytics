# Step 6 – Business tests

## Goal

Meet the last part of the testing requirement: *"at least uniqueness and non-nullity of
keys, relationships between facts and dimensions, **and a business test of your choice**
(for example: the delivery date is never before the purchase date)"*.

Steps 2 to 5 added **generic tests** (`unique`, `not_null`, `relationships`, ...) in the
`.yml` files. This step adds **singular tests**: SQL queries in `tests/` that encode rules
specific to our project.

**How a singular test works:** the query returns the rows that **break** the rule. The test
passes if it returns **0 rows**, and fails otherwise, showing the faulty rows.

## Files

```
tests/
├── _tests.yml                                # description of each test (shown in dbt docs)
├── assert_delivery_not_before_purchase.sql
├── assert_is_late_consistent_with_dates.sql
├── assert_revenue_matches_source.sql
├── assert_payments_match_source.sql
└── assert_one_customer_per_unique_id.sql
```

## The 5 business tests

### 1. `assert_delivery_not_before_purchase` – the example of the assignment

**Rule:** an order can never be delivered before it was purchased.

```sql
select order_id, order_purchase_date_key, order_delivered_customer_date_key
from {{ ref('fct_orders') }}
where order_delivered_customer_date_key is not null
  and order_delivered_customer_date_key < order_purchase_date_key
```

It runs on the final fact table. The `YYYYMMDD` date keys compare in the same order as
dates. Result: **0 rows**, the rule holds for the whole dataset.

### 2. `assert_is_late_consistent_with_dates` – the flag behind the key KPIs

**Rule:** for every delivered order, `is_late = 1` **if and only if** the delivery date is
after the promised date.

`is_late` drives KPI 7 (late rate) and KPI 11 (score gap due to lateness), which answers
the main business question. This test checks that the flag computed in the intermediate
layer agrees with the dates stored in the fact table.

### 3. `assert_revenue_matches_source` – revenue reconciliation

**Rule:** total `price` and total `freight_value` in `fct_order_items` equal the totals of
the **raw** file `olist_order_items_dataset` (tolerance: 1 cent).

Between the raw file and the fact table, the data goes through 2 layers and several joins.
A wrong join could duplicate lines (revenue too high) or lose them (too low). This test
guarantees that **the revenue shown in the dashboard is the revenue in the data**.

### 4. `assert_payments_match_source` – payment reconciliation

**Rule:** the total `payment_value` of `fct_orders` equals the total of the raw payments
file.

2,961 orders had several payments consolidated into one row (step 4). This test proves that
the consolidation **changes the grain, not the amount**: 16,008,872.12 BRL on both sides.

### 5. `assert_one_customer_per_unique_id` – the real customer

**Rule:** `dim_customers` has exactly as many rows as there are distinct
`customer_unique_id` in the raw data (96,096).

KPI 5 (repeat customer rate) is only correct if a person is counted once. This test checks
that the grouping of step 5 neither loses nor splits any customer.

## Results

```
PASS assert_one_customer_per_unique_id
PASS assert_delivery_not_before_purchase
PASS assert_is_late_consistent_with_dates
PASS assert_payments_match_source
PASS assert_revenue_matches_source
Done. PASS=185 WARN=0 ERROR=0
```

## All the project's tests

| Type | Count | What it checks |
|---|---|---|
| `not_null` | 72 | Required columns are filled (keys, dates, measures) |
| `relationships` | 28 | No orphan rows: sources, staging, and **every fact → dimension foreign key** |
| `unique` | 27 | Primary keys of sources, staging, intermediate and dimensions |
| `accepted_values` | 16 | Statuses, payment types, scores 1–5, flags 0/1, IBGE regions |
| `dbt_utils.accepted_range` | 6 | Amounts ≥ 0, delivery time ≥ 0, coordinates inside Brazil |
| `dbt_utils.unique_combination_of_columns` | 5 | Composite keys (order items, payments) |
| **Singular business tests** | **5** | This step |
| `dbt_utils.equal_rowcount` | 3 | Joins neither duplicate nor lose rows |
| `dbt_utils.expression_is_true` | 2 | Delay columns filled only for delivered orders |
| **Total** | **164** | |

Compared with what the assignment requires:

| Required | Where |
|---|---|
| Uniqueness and non-nullity of keys | `unique` + `not_null` on every key, in every layer |
| Relationships between facts and dimensions | `relationships` on the 10 foreign keys of `fct_orders` and `fct_order_items` (`_marts.yml`) |
| A business test | 5 singular tests in `tests/`, including the example of the assignment |

## How to reproduce

```powershell
.venv\Scripts\activate
dbt build                                         # builds everything and runs all tests
dbt test --select test_type:singular              # only the 5 business tests
dbt test --select assert_delivery_not_before_purchase
```

To see the rows a failing test returns:
`dbt test --select <test_name> --store-failures`. The faulty rows are then saved in a
table of the warehouse.
