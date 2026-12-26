# Step 10 – Findings, recommendations and defense

## Goal

Meet task 6 of the assignment: *"Formulate insights: what do we discover in the data and what
would we recommend to management?"*, and prepare Livrable 3 (15-minute defense + questions).

All figures below are computed from the marts. The SQL behind each one can be re-run, and
the dashboard shows the same values ([09_dashboard.md](09_dashboard.md), section 6).

---

## 1. Findings

### Answer to the business question

> *Which categories, regions and sellers generate the revenue, and how much does delivery
> quality affect customer satisfaction?*

**Revenue is concentrated in the Sudeste (65 %) and in a few sellers (10 % of sellers = 67.5 %
of revenue). Delivery quality is the main driver of satisfaction: a late delivery costs
2 stars (4.29 → 2.27), and late orders get 62 % negative reviews against 9 % on time.**

### Answers to the questions suggested by the assignment

| # | Question | Finding | Figures |
|---|---|---|---|
| i | Which categories and regions make the revenue, and how do they evolve? | The **Sudeste** makes two thirds of revenue, São Paulo alone more than a third. No category dominates: the top 5 make 40 %. Activity grows fast. | Sudeste 65.4 % (SP 38.3 %, RJ 13.4 %, MG 11.7 %). Top categories: health_beauty 9.3 %, watches_gifts 8.9 %, bed_bath_table 7.7 %. Jan–Aug 2018 = **2.4×** Jan–Aug 2017. |
| ii | How does the average basket vary by category, payment and region? | Credit card baskets are the largest; vouchers the smallest. | Average basket 137.42 BRL. Credit card 143.66, boleto 121.71, debit card 119.62, voucher 95.66. |
| iii | Do delivery delays lower the review score? | **Yes, strongly, and the longer the delay the lower the score.** | On time 4.29 · 1–3 days late 3.29 · 4–7 days 2.10 · 8+ days ≈ 1.7. Negative reviews: 9.3 % on time vs **62.4 %** late. |
| iv | Which sellers concentrate sales, and which cause problems? | Sales are concentrated, and a small group of large sellers has poor delivery or scores. | Top 10 % of sellers = 67.5 % of revenue. Of 428 sellers with ≥ 50 orders, **32** have a late rate > 15 % or a score < 3.5. They represent only 4.4 % of revenue. |
| v | What share of customers buys again? | **Very few.** Olist is used for one-off purchases. | **3.04 %** of customers placed 2 orders or more. |
| vi | Is there seasonality? | **Black Friday is the peak of the year**; activity is higher on weekdays. | Black Friday 2017: 152,654 BRL in one day, **≈ 9× an average 2017 day**. Nov 2017 = best month (1.0 M BRL). Monday revenue is 1.5× Saturday revenue. |
| vii | Do installments increase the basket? | **Yes.** Customers who pay in many installments buy much more. | Average paid: 1 installment 120 BRL · 2–3: 136 · 4–6: 182 · **7+: 335 BRL**. 7+ installments = 12 % of orders but 26 % of the amount paid. |

### Logistics findings

| Finding | Figures |
|---|---|
| **Geography explains the delays.** Sellers are in the South-East, so customers far away wait longer, pay more freight, and are more often late. | 78 % of revenue comes from Sudeste sellers; the Norte has 5 sellers. Delivery time: Norte 22.5 days, Nordeste 19.9 days, Sudeste 10.7 days. Late rate: Nordeste 12.7 % vs Sudeste 6.1 % (Alagoas 21.4 %). Freight share: Norte 22.7 % vs Sudeste 15.2 %. |
| The **promised date is very cautious**, yet 1 order in 15 is still late. | Average promised time 24.4 days vs actual 12.5 days. Late rate 6.77 %. |
| **Delays peaked in February–March 2018.** | Late rate 14.1 % (Feb) and 19.0 % (Mar) vs 4–7 % in other months. Our data does not explain the cause (hypothesis to check: carriers' capacity after the year-end peak). |
| Satisfaction follows the delays geographically. | Average score: Nordeste 3.90, Norte 3.96 vs Sul 4.13, Sudeste 4.11. |

---

## 2. Recommendations to management

| # | Recommendation | Based on | Expected effect |
|---|---|---|---|
| 1 | **Make on-time delivery the priority satisfaction lever**: alerts on orders at risk of delay, proactive message to the customer. | Delay costs 2 stars; 62 % negative reviews when late. | Higher average score; fewer negative reviews. |
| 2 | **Recruit sellers or open logistics hubs in the Nordeste and Norte**, starting with the worst states (AL, MA, SE). | 78 % of revenue from Sudeste sellers; Nordeste late rate twice the Sudeste. | Shorter delivery times, lower freight, better scores in these regions. |
| 3 | **Coach the 32 problem sellers** (late rate > 15 % or score < 3.5), with a follow-up dashboard page. | They are only 4.4 % of revenue. | Quality improves with little revenue at risk. |
| 4 | **Prepare carrier capacity before Black Friday and for the first quarter.** | Black Friday = 9× a normal day; delays peaked in Feb–Mar 2018. | Avoid the post-peak delay spike. |
| 5 | **Launch a loyalty program** (second-order voucher, follow-up emails). | Only 3 % of customers come back. | Growth that does not rely only on acquiring new customers. |
| 6 | **Promote installment payment on expensive products.** | Baskets with 7+ installments are 2.8× larger. | Higher average basket. |

---

## 3. Limits of the solution

| Limit | Consequence |
|---|---|
| **Data covers Sep 2016 – Oct 2018 only**, with very few orders in 2016 and a partial last month. | Only one complete Black Friday (2017); no conclusion over several years. |
| **No costs, margins or commissions** in the data. | We measure revenue, not profitability. |
| **Revenue = product price** (excluding freight), as defined in Livrable 2. | Differs from the amount paid (16.0 M BRL including freight). |
| **One review per order** (the most recent), and 768 orders have no review. | Scores may over-represent customers who answer surveys. |
| **Order KPIs by seller** (`by item` measures) count an order with 2 sellers for both. | Small bias for multi-seller orders (rare). |
| **Customer address** = the address of the most recent order (250 customers had several). | A customer is counted in one region only. |
| **Correlation, not causation**: late deliveries and low scores go together, but other factors (product quality, seller) may play a role. | The 2-star gap is an association, not a measured causal effect. |
| **Static export** (Parquet) to Power BI. | The dashboard must be refreshed by hand after `dbt build`. |

## 4. Possible improvements

- **Data:** add more enrichments listed in the assignment (population and GDP per state to
  compute revenue per inhabitant; weather to explain delays).
- **dbt:** incremental models for new data; snapshots to follow changes of order status;
  `dbt source freshness`; CI (GitHub Actions) running `dbt build` on every push.
- **Model:** a seller-level fact table (monthly performance) to follow problem sellers over time.
- **Dashboard:** direct connection to DuckDB through ODBC (no manual export); publishing to
  Power BI Service with scheduled refresh.
- **Analysis:** text analysis of review comments (in Portuguese) to understand the causes of
  bad scores beyond delays.

---

## 5. Defense plan (15 minutes)

The assignment asks for: overall approach and modeling choices; the ELT process with dbt and
the difficulties; a **live demo** of the dashboard; limits and improvements. Each member must
be able to answer about the whole project.

| Time | Part | Content | Show |
|---|---|---|---|
| 0:00–1:30 | Context | Business question, 3 axes, target users | Slide |
| 1:30–4:00 | Modeling | 11 KPIs → star schema with 2 grains, why two fact tables, keys, hierarchies | Star schema image |
| 4:00–7:30 | ELT with dbt | Loading (E+L), layers staging → intermediate → marts, seeds, 164 tests, docs | **Lineage graph in `dbt docs`**, a `dbt build` run |
| 7:30–9:00 | Difficulties | Data quality: duplicated geolocation, multiple reviews/payments, `customer_unique_id`, points outside Brazil, malformed cities | Cleaning table |
| 9:00–13:00 | **Live demo** | Narrative path: Overview → Sales → Logistics → Satisfaction → Conclusion; use a filter (e.g. region = Nordeste) | Power BI |
| 13:00–15:00 | Conclusion | Recommendations, limits, improvements | Slide |

**Before the defense:** run `dbt build` and `dbt docs serve` once, open the `.pbix`, and keep
the lineage tab and Power BI open so the demo does not depend on a live build.

---

## 6. Questions to prepare (with answers)

**Why two fact tables instead of one?**
Price and category belong to each product line; payment, delivery and review belong to the
order. One table at line grain would count a review 3 times for an order of 3 products and
distort the average score. Two grains avoid this redundancy.

**What is the grain of each fact table?**
`fct_order_items`: one product of an order (112,650 rows). `fct_orders`: one order (99,441 rows).

**Why surrogate keys rather than the Olist ids?**
They make the model independent of the source ids, give one consistent key type, and are
standard in dimensional modeling. They are generated with `dbt_utils.generate_surrogate_key`
(MD5 of the natural key).

**Why are there no build dependencies from dimensions to facts in the lineage?**
Facts compute their foreign keys with the same macro on the same natural key, so facts and
dimensions can be built independently. The link is guaranteed by `relationships` tests.

**What is a role-playing dimension in your model?**
`dim_date` is used 3 times by `fct_orders`: purchase, delivery and estimated delivery dates.
In Power BI the purchase relationship is active; the other two are inactive and used with
`USERELATIONSHIP`.

**Why didn't you delete canceled orders?**
Livrable 2 says they are excluded from sales KPIs but their status is kept. The
`is_valid_order` flag does this, and the dashboard can still count cancellations.

**How do you define a late order?**
Delivered (status `delivered` and a real delivery date) after the promised date, comparing
dates, not times: the promised date has no time, so a delivery during the promised day is
on time.

**How do you know your figures are correct?**
164 tests, including reconciliation tests: revenue and payments in the star schema equal
the raw files to the cent, and `dim_customers` has exactly one row per real customer. Row
counts are compared between layers.

**Why `customer_unique_id` and not `customer_id`?**
Olist creates a new `customer_id` for every order (99,441 ids for 96,096 people). Without
grouping, every customer would have one order and the repeat rate would be 0 %.

**What is the difference between staging and intermediate?**
Staging cleans one table at a time (types, names, invalid values) with no joins.
Intermediate combines tables and applies the business rules: one review and one payment
per order, delivery and validity flags.

**Why views for staging and intermediate, tables for marts?**
Views store nothing and always reflect the sources. Marts are read by the dashboard, so they
are computed once as tables for speed.

**Why DuckDB?**
A single local file, no server, fast on 1.5 M rows, supported by `dbt-duckdb`. Anyone can
reproduce the project with `pip install`.

**Where do your enrichments come from, and what are the licenses?**
Regions: IBGE, Brazilian public data. Holidays: `holidays` library (MIT), plus retail events
computed by rule. Olist: CC BY-NC-SA 4.0, non-commercial use, compatible with an academic
project. Provenance is in `seeds/_seeds.yml`.

**What would you do with more time?**
See section 4: more enrichments (population, GDP), incremental models and CI, direct DuckDB
connection, review text analysis.

**How did you use AI?**
Declared in the README, as the assignment requires: an assistant helped write models, tests
and documentation; we reviewed, ran and checked every element and can explain it.

---

## 7. Submission checklist (assignment, section 5)

| Deliverable | Content | Status |
|---|---|---|
| 1 | Video (installation of dbt-core and the database) | Submitted |
| 2 | PDF: KPIs + star schema | Submitted ([Livrable2_Belalia_et_Elkandali.pdf](../Livrable2_Belalia_et_Elkandali.pdf)) |
| 3 | **Link to the Git repository** | <https://github.com/mohamedBelalia/Olist-dataset-analytics> |
| 3 | **Dashboard** (file or link) | `dashboard/olist_dashboard.pbix` |
| 3 | **Presentation slides** | To prepare (plan in section 5) |

Before sending the link, check on GitHub that:

- [ ] the README displays the star schema and the step links work;
- [ ] the "Team contributions" section is filled in;
- [ ] `dashboard/olist_dashboard.pbix` is in the repository;
- [ ] `readme/images/lineage_dbt_docs.png` is in the repository;
- [ ] no CSV, `.duckdb` or `exports/` file is in the repository;
- [ ] the repository is **public**, or the professor has access to it.
