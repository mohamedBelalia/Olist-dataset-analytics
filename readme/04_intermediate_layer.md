# Step 4 – Intermediate layer (business rules)

## Goal

Meet the requirement *"**intermediate** (business rules, for example consolidating
payments and reviews per order)"*, and apply the calculation rules of Livrable 2
(section 2, "Règles de calcul") and the cleaning choices it assigns to this layer
(section 4).

Staging cleaned each table separately. The intermediate layer **combines** tables and
applies the rules that define the KPIs. The marts (step 5) only add keys and organize the
data as a star schema.

Models are **views** in the `intermediate` schema.

## Files

```
models/intermediate/
├── _intermediate.yml            # descriptions + tests
├── int_payments_per_order.sql   # payments consolidated per order
├── int_reviews_per_order.sql    # one review per order
└── int_orders_enriched.sql      # one row per order + all business rules
```

## Dependency graph

```
stg_payments ──► int_payments_per_order ──┐
stg_reviews  ──► int_reviews_per_order  ──┤
stg_orders   ─────────────────────────────┼──► int_orders_enriched ──► fct_orders (step 5)
stg_customers ────────────────────────────┘
```

## 1. `int_payments_per_order` – multiple payments

**Problem (Livrable 2):** 2,961 orders (3.0 %) have several payments, e.g. a credit card
plus a voucher. Joining payments directly to orders would duplicate those orders.

**Rule (Livrable 2, section 3):**

| Column | Rule |
|---|---|
| `payment_value` | **Sum** of all the order's payments |
| `payment_installments` | **Maximum** number of installments |
| `main_payment_type` | Payment type with the **highest total amount** in the order |

Checks:
- 99,440 orders, one row each.
- The total paid is identical before and after consolidation (**16,008,872.12 BRL**), so
  no payment is lost or counted twice.
- No order has two payment types with the same amount, so the main type is never
  ambiguous. A tie-break on the type name is still written, so the result is
  deterministic.

## 2. `int_reviews_per_order` – multiple reviews

**Problem (Livrable 2):** 547 orders have several reviews. If every review were kept, these
orders would weigh more than the others in the average score (KPI 9).

**Rule (Livrable 2, section 2):** *"one score per order (most recent review)"*. The review
with the latest `review_answer_timestamp` is kept (`row_number()` + `qualify`). The column
`nb_reviews` keeps track of how many reviews the order had.

Result: 98,673 reviewed orders, one row each.

## 3. `int_orders_enriched` – one row per order with every rule

| Column | Rule | KPI |
|---|---|---|
| `is_valid_order` | `0` if status is `canceled` or `unavailable` (1,234 orders), else `1` | Sales KPIs 1–5 filter on `is_valid_order = 1` |
| `is_delivered` | `1` if status = `delivered` **and** a real delivery date exists | Delay KPIs 6, 7, 11 use these orders only |
| `delivery_days` | Days between purchase and delivery | KPI 6 |
| `is_late` | `1` if delivered after the promised date, `0` if on time | KPI 7, 11 |
| `delay_vs_estimate_days` | Delivery date − promised date (positive = late) | Size of the delay |
| `customer_unique_id` | Real customer, from `stg_customers` | KPI 5 (repeat customers) |
| `main_payment_type`, `payment_value`, `payment_installments` | From `int_payments_per_order` | KPI 2, 3 |
| `review_score` | From `int_reviews_per_order` | KPI 9, 10, 11 |

### Choices and why

- **Orders are flagged, not deleted.** Livrable 2 says canceled and unavailable orders are
  *"excluded from sales KPIs, status kept"*. Keeping them with `is_valid_order = 0` means
  the dashboard can still count cancellations; sales measures filter on
  `is_valid_order = 1`.
- **"Delivered" needs both the status and the date.** 2,965 orders have no delivery date,
  8 of them with status `delivered`. 6 canceled orders do have a delivery date. Requiring
  both conditions gives **96,470 delivered orders**, and delay measures are `null` for all
  other orders, so they cannot distort the averages.
- **Lateness is compared on dates, not times.** The promised date has no time (00:00:00).
  An order delivered at 15:00 on the promised day is therefore **on time**.
- **Left joins for payments and reviews.** 1 order has no payment and 768 orders have no
  review. They stay in the table with `null` values instead of disappearing.

## Results

| Measure | Value |
|---|---|
| Orders | 99,441 |
| Valid orders (`is_valid_order = 1`) | 98,207 |
| Delivered orders (`is_delivered = 1`) | 96,470 |
| Late orders | 6,534 (**6.77 %** of delivered) |
| Average delivery time | **12.5 days** |
| Average score, on time | **4.29 / 5** |
| Average score, late | **2.27 / 5** |

First answer to the business question (KPI 11): **a late delivery costs about 2 stars.**

## Tests (`_intermediate.yml`)

| Test | Checks |
|---|---|
| `unique` + `not_null` on `order_id` | One row per order in each of the 3 models |
| `dbt_utils.equal_rowcount` vs `stg_orders` | `int_orders_enriched` has exactly as many rows as there are orders (joins create no duplicates and lose no orders) |
| `dbt_utils.expression_is_true` (×2) | Delay columns are filled **if and only if** the order is delivered |
| `accepted_values` | Flags are 0/1; payment types; scores 1 to 5 |
| `dbt_utils.accepted_range` | `delivery_days ≥ 0` |
| `relationships` | Consolidated payments and reviews point to existing orders |

## How to reproduce

```powershell
.venv\Scripts\activate
dbt build                           # everything
dbt build --select intermediate     # only this layer (staging must already exist)
```

Result: `PASS=117 WARN=0 ERROR=0`.
