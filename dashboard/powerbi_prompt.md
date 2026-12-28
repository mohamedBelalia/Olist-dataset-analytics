# Task: build the Olist dashboard in Power BI Desktop

Build a 5-page Power BI report from data files that are already prepared, and save it as a
`.pbix` file. Power BI Desktop is open on this computer with a blank, untitled report. Its
interface is in French, so I give the French menu names where they help; wording can vary by
version.

The report is for a university BI project and will be shown live to a professor. It must answer:

> Which categories, regions and sellers generate the marketplace's revenue, and how much does
> delivery quality affect customer satisfaction?

All text in the report is in **English**.

## 1. Files

Project folder: `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt`

**Data to import (all 7):**

| File | One row is | Rows |
|---|---|---|
| `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\exports\fct_orders.parquet` | an order | 99,441 |
| `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\exports\fct_order_items.parquet` | a product line of an order | 112,650 |
| `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\exports\dim_date.parquet` | a day | 1,096 |
| `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\exports\dim_customers.parquet` | a customer | 96,096 |
| `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\exports\dim_sellers.parquet` | a seller | 3,095 |
| `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\exports\dim_products.parquet` | a product | 32,951 |
| `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\exports\dim_payment_types.parquet` | a payment type | 5 |

**To read:**

- Measures: `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\dashboard\measures.dax`
- Background, if needed: `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\readme\09_dashboard.md`

If that document and this prompt disagree, follow this prompt.

**To create:** `C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\dashboard\olist_dashboard.pbix`

## 2. Rules

- Before you start, tell me how you can work here: controlling the screen, a Power BI
  connector, or file access. If you can't read the files or control Power BI, say so and tell
  me what to enable or attach.
- Change nothing in the project except the new `.pbix` file. Don't edit the data files, the
  DuckDB database or `measures.dax`.
- Don't open or modify any other `.pbix` file.
- Don't publish the report online or sign in to an account.
- Don't clean or recalculate the data in Power Query: it is already clean.
- Save after each step below, and take a screenshot of each finished page to check it.
- If a figure differs from section 6, find the cause. Never adjust a measure just to match it.

## 3. Data model

### Import

For each file, use **Obtenir les données → Parquet**, or a blank query with this formula,
changing the file name:

```
= Parquet.Document(File.Contents("C:\Users\lenovo\Documents\Master\BI\Livrables\projet_bi\projet_bi_dbt\exports\fct_orders.parquet"))
```

- Use Import mode, and name each table exactly like its file, without `.parquet`.
- Check the types: `*_date_key` whole number; `price`, `freight_value`, `payment_value` decimal
  number; `dim_date[date]` date. The other `*_key` columns are text.
- In the options of the current file, turn off automatic date/time and the automatic detection
  of relationships.

### Relationships

Create exactly these 10. All are many-to-one, with a **single** filter direction from the
dimension to the fact. Delete any others that Power BI created.

| From (many) | To (one) | Active |
|---|---|---|
| `fct_orders[order_purchase_date_key]` | `dim_date[date_key]` | Yes |
| `fct_orders[order_delivered_customer_date_key]` | `dim_date[date_key]` | **No** |
| `fct_orders[order_estimated_delivery_date_key]` | `dim_date[date_key]` | **No** |
| `fct_orders[customer_key]` | `dim_customers[customer_key]` | Yes |
| `fct_orders[payment_type_key]` | `dim_payment_types[payment_type_key]` | Yes |
| `fct_order_items[order_purchase_date_key]` | `dim_date[date_key]` | Yes |
| `fct_order_items[customer_key]` | `dim_customers[customer_key]` | Yes |
| `fct_order_items[payment_type_key]` | `dim_payment_types[payment_type_key]` | Yes |
| `fct_order_items[product_key]` | `dim_products[product_key]` | Yes |
| `fct_order_items[seller_key]` | `dim_sellers[seller_key]` | Yes |

**Never link the two fact tables**, even though both have `order_id`.

### Settings

- Mark `dim_date` as the date table, using the column `date`.
- Sort `month_name` by `month`, and `day_of_week` by `day_of_week_number`.
- Hide all `*_key` columns, `is_valid_order` and `is_delivered` from the report view.

## 4. Measures

Create an empty table named `_Measures`. Add every measure from `measures.dax` to it, with the
same names. At the end of the file, `Delay Bucket` and `Installments Bucket` are **calculated
columns**: create them in `fct_orders`.

If your version has the DAX query view, you can define all the measures in one query and add
them to the model from there. It is faster than creating them one by one.

**Two measures in the file are wrong.** DAX treats a blank as 0, so they count orders without a
review as negative and undelivered orders as on time. Use these versions instead:

```dax
Negative Review Rate % =
DIVIDE (
    CALCULATE ( COUNTROWS ( fct_orders ), fct_orders[review_score] IN { 1, 2 } ),
    CALCULATE ( COUNTROWS ( fct_orders ), NOT ISBLANK ( fct_orders[review_score] ) )
)

Avg Score On Time =
CALCULATE ( [Avg Review Score], fct_orders[is_late] == 0 )
```

Formats: percentages with 1 decimal (`Repeat Customer Rate %` with 2); `Revenue` with no
decimals; `Average Basket` and scores with 2; `Avg Delivery Days` with 1. Amounts are in
Brazilian reais: write **BRL**, not $ or €.

**Check section 6 now, before you create any page.**

## 5. Pages

### Design, for all pages

- 16:9 pages, white or very light background, one font.
- Dark blue as the main color, grey for secondary items, and **orange only for late deliveries
  and problems**.
- The page title states the message, as written below. Each visual has a short, clear title.
- Sort bars from largest to smallest. No pie charts, no 3D, no unnecessary gridlines.
- Page navigation buttons in the same place on every page.
- Synced slicers on pages 1 to 4: `dim_date[year]` and `dim_customers[customer_region]`. Leave
  them with nothing selected.
- On monthly charts, keep only `year_month` from `2017-01` to `2018-08`. The other months have
  almost no orders and give misleading values. Set this filter on the visual, not on the page.

### Page 1 – Overview

Title: **13.5 M BRL of revenue, but 1 order in 15 arrives late**

- 6 cards: `Revenue`, `Orders`, `Average Basket`, `Avg Delivery Days`, `Late Rate %`,
  `Avg Review Score`.
- Line chart: `Revenue` by `dim_date[year_month]`.
- Text box with the business question and one line on what each page answers.

### Page 2 – Sales

Title: **The Sudeste makes 65% of revenue, and Black Friday 2017 is the peak of the year**

- Line chart: `Revenue` by `year_month`, with a note on 2017-11 ("Black Friday").
- Column chart: `Revenue MoM Growth %` by `year_month`.
- Bar chart: top 10 `dim_products[product_category_name_english]` by `Revenue`.
- Bar chart: `Revenue` by `dim_customers[customer_region]`, with drill-down to `customer_state`.
- Bar chart: `Average Basket` by `dim_payment_types[payment_type_label]`.
- Column chart: `Avg Payment per Order` by `fct_orders[Installments Bucket]`, sorted by bucket;
  exclude the blank.
- Card: `Repeat Customer Rate %`.

If there are too many visuals to read comfortably, leave out the growth chart first.

Add a slicer on `product_category_name_english` to **this page only**. Categories don't filter
`fct_orders`, so turn off its interaction with the installments chart and the repeat customer
card.

### Page 3 – Logistics

Title: **The North and Northeast wait about twice as long as the Sudeste**

- Bar chart: `Avg Delivery Days` by `customer_region`.
- Bar chart: `Late Rate %` by `customer_region`, highest bar in orange.
- Bar chart: top 10 `customer_state` by `Late Rate %`.
- Line chart: `Late Rate %` by `year_month`, with a note on the peak in 2018-03.
- Bar chart: `Freight Share %` by `customer_region`.

### Page 4 – Satisfaction

Title: **A late delivery costs 2 stars**

- 3 cards: `Avg Score On Time`, `Avg Score Late`, `Score Gap (On Time - Late)`.
- Column chart: `Avg Review Score` by `fct_orders[Delay Bucket]`, sorted by bucket, axis from 0
  to 5; exclude the blank. This is the main visual of the report, so make it the largest.
- Column chart: `Negative Review Rate %` by `fct_orders[is_late]`, shown as "On time" and "Late";
  exclude the blank. Create a small calculated column for these labels if needed.
- Table of sellers: `seller_id`, `seller_state`, `Orders (items)`, `Revenue`,
  `Late Rate % (by item)`, `Avg Review Score (by item)`. Keep only sellers with
  `Orders (items)` ≥ 50. Sort by late rate, and color late rates above 15% and scores below 3.5
  in orange.

Visuals with a seller or a category must use the `(by item)` measures. The normal versions would
show the same value on every row.

### Page 5 – Conclusion

Title: **Delivering on time is the main lever for satisfaction**

Text only, in two columns:

- **Findings:** the Sudeste makes 65.4% of revenue; late orders score 2.27 against 4.29 on time;
  62% of late orders get a negative review against 9% on time; the Nordeste has the highest late
  rate (12.7%); only 3% of customers buy again.
- **Recommendations:** alert customers early when an order may be late; recruit sellers or add
  logistics hubs in the Nordeste and Norte; follow up large sellers with a late rate above 15%
  or a score below 3.5; prepare carriers before Black Friday; launch a loyalty offer.

Add a small note: *"These figures show an association between lateness and low scores, not proof
of cause."*

## 6. Expected values

I calculated these from the same files. With no filter selected:

| Measure | Expected |
|---|---|
| `Revenue` | 13,494,400.74 |
| `Orders` | 98,207 |
| `Average Basket` | 137.42 |
| `Customers` | 94,990 |
| `Repeat Customer Rate %` | 3.04% |
| `Avg Delivery Days` | 12.5 |
| `Late Rate %` | 6.8% (6.77) |
| `Freight Share %` | 16.6% |
| `Avg Review Score` | 4.09 |
| `Negative Review Rate %` | 14.7% |
| `Avg Score On Time` / `Avg Score Late` | 4.29 / 2.27 |
| `Score Gap (On Time - Late)` | 2.02 |

| Chart | Expected |
|---|---|
| Revenue by region | Sudeste 8,824,157 · Sul 1,936,844 · Nordeste 1,538,240 · Centro-Oeste 861,227 · Norte 333,933 |
| Top 3 categories | health_beauty, watches_gifts, bed_bath_table |
| Best month | 2017-11: 1,003,862 |
| Average basket | Credit card 143.66 · Boleto 121.71 · Debit card 119.62 · Voucher 95.66 |
| Average payment by installments | 120 · 136 · 182 · 335 |
| Delivery days by region | Norte 22.5 · Nordeste 19.9 · Centro-Oeste 14.9 · Sul 14.0 · Sudeste 10.7 |
| Late rate by region | Nordeste 12.7% · Norte 8.6% · Centro-Oeste 6.5% · Sudeste 6.1% · Sul 5.9% |
| Highest late rates by state | AL 21.4% · MA 17.4% · SE 15.2% |
| Peak late rate by month | 2018-03: 19.0% |
| Freight share by region | Norte 22.7% · Nordeste 21.7% · Centro-Oeste 17.6% · Sul 17.6% · Sudeste 15.2% |
| Score by delay bucket | 4.29 · 3.29 · 2.10 · 1.67 · 1.72 |
| Negative reviews | On time 9.3% · Late 62.4% |
| Sellers with at least 50 orders | 428 |

Common causes of a difference:

- **Negative reviews 15.5% or on-time score 4.21:** the two corrected measures weren't used.
- **The same value on every bar:** a relationship is missing or inactive.
- **Empty growth:** `dim_date` isn't marked as the date table.

## 7. Order of work

1. Import the 7 files, check the row counts, and save.
2. Create the relationships and settings, and save.
3. Create the measures and the 2 columns, and check them against section 6. **Stop and show me
   the results.**
4. Build page 4 first, because it has the main message. **Stop and show me a screenshot** so I
   can approve the style.
5. Build pages 1, 2, 3 and 5 in the same style.
6. Test the slicers and the navigation buttons, then clear all the slicers and save.

At the end, tell me where the file is, which values you checked, and anything missing or
different from this request.
