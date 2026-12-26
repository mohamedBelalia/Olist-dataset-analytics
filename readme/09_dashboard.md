# Step 9 – Dashboard (Power BI)

## Goal

Meet task 5 of the assignment: *"Build the dashboard: clear navigation, relevant filters,
suitable visuals, **at least one narrative path**"*, with the expectations on the dashboard:

- **Suitable visuals:** a line for a trend over time, sorted bars to compare categories, no pie
  chart with dozens of slices, no 3D effect.
- **Narrative path:** *"a sequence of at least 3 pages answering a business question, with one
  key message per page (titles that state the message) and a conclusion"*.

Tool chosen: **Power BI Desktop** (free, Windows).

## Files

```
├── export_marts.py               # exports the marts to exports/*.parquet
├── exports/                      # generated, not versioned
├── dashboard/
│   ├── measures.dax              # the 11 KPIs as DAX measures + 2 calculated columns
│   └── olist_dashboard.pbix      # the Power BI file (to create, see below)
└── models/marts/_exposures.yml   # declares the dashboard in dbt (appears in the lineage)
```

## 1. Export the star schema

Power BI does not read DuckDB files natively. The marts are exported to **Parquet**, which
keeps column types (integers, decimals, dates):

```powershell
.venv\Scripts\activate
dbt build                  # marts up to date
python export_marts.py     # → exports/*.parquet (7 files, ~27 MB)
```

`python export_marts.py --csv` writes CSV files instead, for tools without Parquet support.

## 2. Load the data in Power BI

1. **Get data → Parquet**, then select `exports/fct_orders.parquet`. Repeat for the 7 files.
2. Check in Power Query that `price`, `freight_value` and `payment_value` are **Decimal number**
   and the `*_date_key` columns are **Whole number**. Then **Close & Apply**.
3. To refresh after a new `dbt build`: run `python export_marts.py` again, then **Refresh** in
   Power BI.

## 3. Data model (relationships)

**Model view → Manage relationships.** All relationships are **many-to-one, single direction**
(dimension filters fact), as in the star schema:

| From (many) | To (one) | Active |
|---|---|---|
| `fct_orders[order_purchase_date_key]` | `dim_date[date_key]` | ✅ yes |
| `fct_orders[order_delivered_customer_date_key]` | `dim_date[date_key]` | ❌ inactive (role-playing, use `USERELATIONSHIP`) |
| `fct_orders[order_estimated_delivery_date_key]` | `dim_date[date_key]` | ❌ inactive |
| `fct_orders[customer_key]` | `dim_customers[customer_key]` | ✅ |
| `fct_orders[payment_type_key]` | `dim_payment_types[payment_type_key]` | ✅ |
| `fct_order_items[order_purchase_date_key]` | `dim_date[date_key]` | ✅ |
| `fct_order_items[customer_key]` | `dim_customers[customer_key]` | ✅ |
| `fct_order_items[payment_type_key]` | `dim_payment_types[payment_type_key]` | ✅ |
| `fct_order_items[product_key]` | `dim_products[product_key]` | ✅ |
| `fct_order_items[seller_key]` | `dim_sellers[seller_key]` | ✅ |

**No relationship between the two fact tables.** Linking them on `order_id` would create
two paths from `dim_date` and `dim_customers` to `fct_order_items`, and Power BI refuses
ambiguous models. Order-level KPIs by seller or category use the `(by item)` measures, which
pass the orders through `TREATAS` (see section 4).

Model settings:

- **Mark `dim_date` as date table** (Table tools → Mark as date table → column `date`). This is
  required by the time-intelligence measure of KPI 4.
- **Sort `month_name` by `month`** and `day_of_week` by `day_of_week_number`
  (Column tools → Sort by column), otherwise months are in alphabetical order.
- **Data category:** `customer_state` / `seller_state` → *State or Province*;
  `geolocation_lat` → *Latitude*; `geolocation_lng` → *Longitude* (for maps).
- **Hide** technical columns in report view: the `*_key` columns, `is_valid_order`,
  `is_delivered`.
- **Hierarchies** (right-click a column → Create hierarchy), as in Livrable 2:
  `dim_date`: year → quarter → month → date; `dim_customers`: customer_region →
  customer_state → customer_city; same for `dim_sellers`; `dim_products`:
  product_category_name_english → product_id.

## 4. Measures

All measures are in [dashboard/measures.dax](../dashboard/measures.dax). Create an empty
table `_Measures` (Home → Enter data → OK), then add each measure with **New measure**.

| KPI (Livrable 2) | Measure | Format |
|---|---|---|
| 1 Revenue | `Revenue` | Currency, 0 decimals |
| 2 Orders | `Orders` | Whole number |
| 3 Average basket | `Average Basket` | Currency, 2 decimals |
| 4 Monthly growth | `Revenue MoM Growth %` | Percentage |
| 5 Repeat customers | `Repeat Customer Rate %` | Percentage, 2 decimals |
| 6 Delivery time | `Avg Delivery Days` | Decimal, 1 decimal |
| 7 Late rate | `Late Rate %` | Percentage |
| 8 Freight share | `Freight Share %` | Percentage |
| 9 Average score | `Avg Review Score` | Decimal, 2 decimals |
| 10 Negative reviews | `Negative Review Rate %` | Percentage |
| 11 Score gap | `Score Gap (On Time - Late)` | Decimal, 2 decimals |

Livrable 2 rules applied in the measures:

- **Sales** measures filter `is_valid_order = 1` (canceled/unavailable excluded).
- **Delay** measures filter `is_delivered = 1`.
- **`(by item)` measures** (late rate, score, negative reviews, score gap) compute an order
  KPI for the orders that contain the seller or category shown on the axis:
  `CALCULATE([Late Rate %], TREATAS(VALUES(fct_order_items[order_id]), fct_orders[order_id]))`.

Two **calculated columns** in `fct_orders` (end of `measures.dax`): `Delay Bucket` and
`Installments Bucket`. Sort them alphabetically: their numeric prefix gives the order.

## 5. Narrative path

Each page title **states the message**. The pages answer the 3 axes of the business
question, then conclude.

**Filters on every page** (synced slicers: View → Sync slicers): year, customer region,
product category. Navigation buttons between pages (Insert → Buttons → Navigator → Page
navigator).

### Page 1 – Overview

*Title: "13.5 M BRL of revenue, but 1 order in 15 arrives late"*

| Visual | Content |
|---|---|
| 6 KPI cards | Revenue, Orders, Average Basket, Avg Delivery Days, Late Rate %, Avg Review Score |
| Line chart | `Revenue` by `dim_date[year_month]` |
| Text | The business question + what each next page answers |

### Page 2 – Sales

*Title: "The Sudeste makes 65 % of revenue, and Black Friday 2017 is the peak of the year"*

| Visual | Content | Question |
|---|---|---|
| Line chart | `Revenue` and `Revenue MoM Growth %` by `year_month`; annotate Nov 2017 | KPI 4, seasonality |
| Sorted bar chart (top 10) | `Revenue` by `product_category_name_english` | KPI 1 by category |
| Sorted bar chart or filled map | `Revenue` by `customer_state` (drill: region → state) | KPI 1 by region |
| Clustered bar | `Average Basket` by `payment_type_label` | KPI 3 |
| Column chart | `Avg Payment per Order` by `Installments Bucket` | Question vii |
| Card | `Repeat Customer Rate %` | KPI 5 |

### Page 3 – Logistics

*Title: "The North and Northeast wait twice as long, and the Northeast is late twice as often"*

| Visual | Content | KPI |
|---|---|---|
| Sorted bar chart | `Avg Delivery Days` by `customer_state` | 6 |
| Sorted bar chart | `Late Rate %` by `customer_region` | 7 |
| Line chart | `Late Rate %` by `year_month` (peak in March 2018) | 7 over time |
| Map (bubbles) | `Late Rate %` by state, using lat/lng | 7 |
| Bar chart | `Freight Share %` by `customer_region` | 8 |

### Page 4 – Satisfaction

*Title: "A late delivery costs 2 stars"*

| Visual | Content | KPI |
|---|---|---|
| 2 cards + 1 card | `Avg Score On Time` (4.29), `Avg Score Late` (2.27), `Score Gap` (2.02) | 11 |
| Column chart | `Avg Review Score` by `Delay Bucket` (drop from 4.29 to 1.7) | 11 in detail |
| Clustered bar | `Negative Review Rate %` on time vs late (9 % vs 62 %) | 10 |
| Table (sellers ≥ 50 orders) | `seller_id`, `seller_state`, `Revenue`, `Late Rate % (by item)`, `Avg Review Score (by item)`, conditional formatting | Problem sellers (question iv) |
| Sorted bar chart | `Score Gap (by item)` by category | 11 by category |

### Page 5 – Conclusion and recommendations

*Title: "Delivering on time in the Northeast is the main lever for satisfaction"*

Text page: 3–4 findings with their figures, and the recommendations (step 10).

## 6. Expected values (to check the dashboard)

Computed in SQL on the marts. With no filter, the dashboard must show the same values;
otherwise a measure or a relationship is wrong.

| Measure | Expected value |
|---|---|
| Revenue | 13,494,400.74 |
| Orders | 98,207 |
| Average Basket | 137.42 |
| Customers | 94,990 |
| Repeat Customer Rate % | 3.04 % |
| Avg Delivery Days | 12.5 |
| Late Rate % | 6.77 % |
| Freight Share % | 16.6 % |
| Avg Review Score | 4.09 |
| Negative Review Rate % | 14.7 % |
| Avg Score On Time / Late | 4.29 / 2.27 |

| Breakdown | Expected |
|---|---|
| Revenue by year | 2016: 44,726 · 2017: 6,108,492 · 2018: 7,341,182 |
| Best month | 2017-11: 1,003,862 |
| Black Friday 2017 (24/11) | 152,654 (≈ 9× an average 2017 day) |
| Top states | SP 38.3 % · RJ 13.4 % · MG 11.7 % |
| Top categories | health_beauty 9.3 % · watches_gifts 8.9 % · bed_bath_table 7.7 % |
| Average basket by payment | credit_card 143.66 · boleto 121.71 · debit_card 119.62 · voucher 95.66 |
| Avg payment by installments | 1: 120 · 2–3: 136 · 4–6: 182 · 7+: 335 |
| Late rate, worst states | AL 21.4 % · MA 17.4 % · SE 15.2 % |
| Score by delay | on time 4.29 · 1–3 days 3.29 · 4–7 days 2.10 · 8–14 days 1.67 · 15+ days 1.72 |
| Negative reviews | on time 9.3 % · late 62.4 % |
| Sellers | top 10 % of sellers = 67.5 % of revenue; of 428 sellers with ≥ 50 orders, 23 have a late rate > 15 % and 18 an average score < 3.5 |

## 7. dbt exposure

`models/marts/_exposures.yml` declares the dashboard as a dbt **exposure**. It appears in
`dbt docs` as the last node of the lineage graph, depending on the 7 marts. Anyone can then
see which tables the dashboard uses, and what a change to a model could affect
(`dbt ls --select +exposure:olist_marketplace_dashboard`).

## 8. Saving

Save the file as `dashboard/olist_dashboard.pbix`. It is versioned with the project, so the
professor can open it directly without rebuilding anything.
