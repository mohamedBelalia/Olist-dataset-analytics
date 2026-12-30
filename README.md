# Olist e-commerce analytics: from raw CSV files to a Power BI dashboard

[![CI](https://github.com/mohamedBelalia/Olist-dataset-analytics/actions/workflows/ci.yml/badge.svg)](https://github.com/mohamedBelalia/Olist-dataset-analytics/actions/workflows/ci.yml)
![dbt](https://img.shields.io/badge/dbt--core-1.12-FF694B)
![DuckDB](https://img.shields.io/badge/DuckDB-2.0-FFF000)
![Python](https://img.shields.io/badge/Python-3.10–3.13-3776AB)
![Power BI](https://img.shields.io/badge/Power%20BI-dashboard-F2C811)

An ELT pipeline that turns 100,000 orders from a Brazilian marketplace into a tested star
schema and a 5-page dashboard.

> **Which categories, regions and sellers generate the marketplace's revenue, and how much does
> delivery quality affect customer satisfaction?**

**The main finding: a late delivery goes with a loss of 2 stars.** Orders delivered on time score
4.29 out of 5 on average; late orders score 2.27.

| 9 | 19 | 164 | 11 | 5 |
|:---:|:---:|:---:|:---:|:---:|
| raw files | dbt models | data tests | KPIs | dashboard pages |

**Contents:** [Findings](#findings) · [Architecture](#architecture) · [Data model](#data-model) ·
[Quick start](#quick-start) · [Dashboard](#dashboard) · [Data quality](#data-quality) ·
[Project structure](#project-structure) · [Limits](#limits-and-next-steps) ·
[Data sources](#data-sources-and-licenses) · [Team](#team)

---

## Findings

### The later the delivery, the lower the score

[![Satisfaction page: the average score falls from 4.29 for on-time orders to 1.67 for orders 8 to 14 days late](dashboard/images/satisfaction_img1.png)](dashboard/images/satisfaction_img1.png)

The score drops by a full star with a delay of only 1 to 3 days, and falls below 2 after a week.
62.4% of late orders get a negative review (1 or 2 stars), against 9.3% of on-time orders.

<details>
<summary><b>Is it still true for 2018 alone?</b></summary>

Yes: on-time orders score 4.30 and late orders 2.24, a gap of 2.06 stars.

![Satisfaction page filtered on 2018](dashboard/images/satisfaction_img2.png)

</details>

### Key figures

| Topic | KPI | Result |
|---|---|---|
| **Sales** | Revenue (without freight) | 13.49 M BRL |
| | Orders | 98,207 |
| | Average basket | 137.42 BRL |
| | Share of the Sudeste region | 65.4% |
| | Customers who ordered again | 3.04% |
| **Logistics** | Average delivery time | 12.5 days (Norte 22.5, Sudeste 10.7) |
| | Late deliveries | 6.77% (Nordeste 12.7%, Sudeste 6.1%) |
| | Freight compared with price | 16.6% |
| **Satisfaction** | Average score | 4.09 / 5 |
| | Negative reviews | 14.7% |

- **Black Friday is the peak.** November 24, 2017 brought in about 9 times the revenue of an
  average day that year.
- **Sales are concentrated.** The top 10% of sellers make about 67% of the revenue.
- **Installments go with larger orders.** Customers paying in 7 or more installments spend
  335 BRL per order on average, against 120 BRL in a single payment.

### Recommendations

1. **Warn customers early** when an order may be late.
2. **Recruit sellers or open logistics hubs in the Nordeste and Norte**, where customers wait the
   longest.
3. **Follow up large sellers** with a late rate above 15% or a score below 3.5.
4. **Prepare carriers before Black Friday.**
5. **Launch a loyalty offer**, since very few customers come back.

---

## Architecture

```mermaid
flowchart LR
    CSV["9 Olist<br/>CSV files"] -->|load_source_data.py| RAW[("source_data<br/>raw tables")]
    RAW --> STG["staging<br/>9 views"]
    STG --> INT["intermediate<br/>3 views"]
    STG --> MART["marts<br/>7 tables"]
    INT --> MART
    SEED["seeds<br/>regions, holidays"] --> MART
    MART -->|export_marts.py| PQ["Parquet files"]
    PQ --> PBI["Power BI<br/>dashboard"]
```

The project follows the **ELT** approach: the raw files are loaded unchanged into DuckDB, then
transformed there by dbt.

| Layer | Role | Example |
|---|---|---|
| **Sources** | Raw data, never modified | `olist_orders_dataset` |
| **Seeds** | External data added to Olist | State → region |
| **Staging** | Clean each table: types, names, invalid values | Missing category → `unknown` |
| **Intermediate** | Combine tables and apply the business rules | One payment row per order |
| **Marts** | Star schema, ready for analysis | `fct_orders` |

### Main technical choices

| Choice | Reason |
|---|---|
| **DuckDB** | A single local file, with no server to install |
| **Views, then tables** | Staging and intermediate store nothing; the marts are calculated once |
| **Rules in one place** | Definitions such as "late" are in `int_orders_enriched`, which feeds both fact tables |
| **Orders flagged, not deleted** | Canceled orders leave the sales KPIs but can still be counted |
| **Parquet export** | Power BI doesn't read DuckDB natively, and Parquet keeps the column types |

---

## Data model

Two fact tables share dimensions (a constellation schema). The diagram labels are in French.

![Star schema with 2 fact tables and 5 dimensions](docs/images/star_schema.png)

| Table | One row is | Rows |
|---|---|---|
| `fct_order_items` | a product line of an order | 112,650 |
| `fct_orders` | an order | 99,441 |
| `dim_date` | a day, with holidays and retail events | 1,096 |
| `dim_customers` | a real customer | 96,096 |
| `dim_sellers` | a seller | 3,095 |
| `dim_products` | a product | 32,951 |
| `dim_payment_types` | a payment type | 5 |

**Why two fact tables?** The price belongs to a product line, but the delivery and the review
belong to the whole order. In a single table, the review of an order with 3 products would count
3 times in the average score.

The marts also contain a few columns added after the diagram was drawn, such as `is_valid_order`
and `is_delivered`. The [online documentation](https://mohamedbelalia.github.io/Olist-dataset-analytics/) describes every column
and shows the lineage graph.

---

## Quick start

**You need** Python 3.10 to 3.13 and Git. Power BI Desktop (Windows) is only needed for the
dashboard.

**1. Install**

```powershell
git clone https://github.com/mohamedBelalia/Olist-dataset-analytics.git
cd Olist-dataset-analytics
python -m venv .venv
.venv\Scripts\activate              # macOS / Linux: source .venv/bin/activate
pip install -r requirements.txt
dbt deps
```

**2. Get the data**

Download the [Olist dataset from Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
(about 120 MB) and extract the 9 CSV files into `data/`.

**3. Build and test**

```powershell
python load_source_data.py          # CSV files → DuckDB
dbt build                           # builds the models and runs the tests
```

The last line should show `PASS=185 WARN=0 ERROR=0`: 19 models, 2 seeds and 164 tests.

<details>
<summary><b>No Kaggle account? Try it with the small sample</b></summary>

The repository contains 889 orders, used by the CI. They are enough to run the pipeline, but
**not to calculate KPIs**: rare cases are over-represented on purpose.

```powershell
$env:OLIST_DB = "sample.duckdb"     # macOS / Linux: export OLIST_DB=sample.duckdb
python load_source_data.py ci/sample_data
dbt build
```

</details>

<details>
<summary><b>Useful commands</b></summary>

| Command | Use |
|---|---|
| `dbt docs generate`, then `dbt docs serve` | Browse the documentation locally |
| `dbt build --select +fct_orders` | Build a model and everything it depends on |
| `dbt test --select test_type:singular` | Run only the 5 business tests |
| `dbt show --select stg_orders --limit 5` | Preview a model |

</details>

---

## Dashboard

Open [olist_dashboard.pbix](dashboard/olist_dashboard.pbix) in Power BI Desktop. The data is
included, so you can explore it without running the pipeline.

The report has five pages. Each title states the message of the page, and the first four can be
filtered by year and customer region. The KPI formulas are in
[measures.dax](dashboard/measures.dax). Click an image to enlarge it.

### 1. Overview: 13.5 M BRL of revenue, but 1 order in 15 arrives late

Revenue grew quickly until November 2017, then stayed between about 0.7 and 1.0 M BRL per month.

[![Overview page: six key figures and monthly revenue from January 2017 to August 2018](dashboard/images/overview_img1.png)](dashboard/images/overview_img1.png)

### 2. Sales: where the revenue comes from

This page can also be filtered by product category. The example shows **`computers_accessories`
only**: 0.90 M BRL of revenue, with a peak in February 2018. The page title and the Black Friday
note describe all categories together.

[![Sales page filtered on computers_accessories: revenue by month, region, payment type and installments](dashboard/images/sales_img1.png)](dashboard/images/sales_img1.png)

### 3. Logistics: the North and Northeast wait about twice as long as the Sudeste

The Norte waits the longest (22.5 days), but the Nordeste is late most often (12.7%), with 21.4%
in the state of Alagoas (AL). The late rate peaked at 19.0% in March 2018.

[![Logistics page: delivery time, late rate and freight share by region, and late rate by month](dashboard/images/logistics_img1.png)](dashboard/images/logistics_img1.png)

### 4. Satisfaction: a late delivery costs 2 stars

This page is shown in [Findings](#the-later-the-delivery-the-lower-the-score). It also lists the
sellers with at least 50 orders, with high late rates and low scores in orange.

### 5. Conclusion: delivering on time is the main lever for satisfaction

This page sums up the findings and the [recommendations](#recommendations).

### Update the data

Run `dbt build`, then `python export_marts.py`, and click **Refresh** in
Power BI. The report looks for the Parquet files where they were on the author's computer, so
first change the path in *Transform data → Data source settings*.

---

## Data quality

### Problems found and how we handle them

| Problem | Volume | Solution |
|---|---|---|
| Several payments for one order | 2,961 orders | Amounts added up, one row per order |
| Several reviews for one order | 547 orders | Most recent review kept |
| Canceled or unavailable orders | 1,234 orders | Flagged and left out of the sales KPIs |
| No delivery date | 2,965 orders | Left out of the delivery KPIs |
| A new `customer_id` for each order | 99,441 ids for 96,096 people | Grouped by `customer_unique_id` |
| Many GPS points per zip code | 1,000,163 points | One average point per zip code |
| GPS points outside Brazil | 42 points | Removed |
| Products without a category | 610 products | Category `unknown` |

**Why it matters:** joining products directly to the raw payments would repeat some lines and
raise the total sales from 13.59 M to 14.21 M BRL, all orders included.

### 164 automatic tests

- **Keys:** unique and never empty, in every layer.
- **Relationships:** every key in a fact table exists in its dimension.
- **Values:** statuses, scores, amounts and coordinates stay within the allowed limits.
- **Row counts:** joins neither lose nor duplicate rows.
- **5 business tests,** in [tests/](tests/). Two of them check that the total sales and payments
  match the raw files to the cent.

[GitHub Actions](.github/workflows/ci.yml) rebuilds the project and runs all the tests on the
sample, for each pull request and each push to `main`.

---

## Project structure

```
├── load_source_data.py       loads the CSV files into DuckDB
├── explore_olist.py          first exploration of the raw data
├── export_marts.py           exports the star schema for Power BI
├── models/
│   ├── staging/              9 models: cleaning
│   ├── intermediate/         3 models: business rules
│   └── marts/                7 models: star schema
├── seeds/                    regions and holidays
├── tests/                    5 business tests
├── macros/                   schema names
├── scripts/                  create the holidays seed and the CI sample
├── dashboard/                Power BI report and DAX measures
├── ci/sample_data/           889 orders for the CI
├── data/                     Olist files (to download)
├── dbt_project.yml           dbt configuration
└── profiles.yml              DuckDB connection
```

---

## Limits and next steps

**Limits**

- The data stops in 2018 and has very few orders in 2016, so only one full Black Friday can be
  studied.
- It contains no costs: we measure revenue, not profit.
- Late deliveries and low scores are **associated**. This doesn't prove that lateness is the only
  cause.

**Next steps**

- Add the population and income of each state, to compare revenue per inhabitant.
- Analyze the text of the reviews to find other causes of dissatisfaction.
- Connect Power BI directly to the database, to avoid the manual export.

---

## Data sources and licenses

| Source | Used for | License |
|---|---|---|
| [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) | All the orders, 2016–2018 | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/), non-commercial use |
| [IBGE](https://www.ibge.gov.br/geociencias/organizacao-do-territorio/divisao-regional.html) | Region of each state | Public data of the Brazilian government |
| [`holidays` library](https://github.com/vacanza/holidays) | Public holidays in Brazil | MIT |

The retail events, such as Black Friday, are calculated from calendar rules. The origin of each
added file is recorded in [_seeds.yml](seeds/_seeds.yml). The Olist data is anonymized, and we
made no attempt to identify customers or sellers.

---

## Team

Final project of the **Business Intelligence** module, Master IA 2026, Faculté des Sciences
Semlalia, Marrakech. Supervised by **Pr. Jihad Zahir**.

| Member | Contribution |
|---|---|
| Mohamed Belalia | *[to complete]* |
| Mohamed Elkandali | *[to complete]* |

**Use of generative AI.** As allowed by the assignment, we used an AI assistant (Claude, by
Anthropic) to help write the dbt models, tests and documentation, profile the data and build the
dashboard. We reviewed, ran and checked every choice, and each of us can explain the whole
project.
