# Olist e-commerce marketplace – BI project with dbt

[![CI](https://github.com/mohamedBelalia/Olist-dataset-analytics/actions/workflows/ci.yml/badge.svg)](https://github.com/mohamedBelalia/Olist-dataset-analytics/actions/workflows/ci.yml)

End-of-module project, **Business Intelligence**, Master IA 2026 – Faculté des Sciences
Semlalia, Marrakech. Supervised by **Pr. Jihad Zahir**.

**Team:** Mohamed Belalia, Mohamed Elkandali

ELT pipeline built with **dbt-core** on **DuckDB**. It turns the raw Olist Brazilian
e-commerce data into a star schema that feeds a dashboard for sales, logistics and customer
satisfaction.

---

## Business question

> **Which categories, regions and sellers generate the marketplace's revenue, and how much
> does delivery quality affect customer satisfaction?**

| Axis | Question | KPIs |
|---|---|---|
| Sales | Where is the revenue made (categories, regions, period) and how does it evolve? | 1 Revenue · 2 Orders · 3 Average basket · 4 Monthly growth · 5 Repeat customers |
| Logistics | Are orders delivered on time, and where are the delays? | 6 Delivery time · 7 Late rate · 8 Freight share |
| Satisfaction | Do delays lower the scores, and which sellers cause problems? | 9 Average score · 10 Negative reviews · 11 Score gap due to lateness |

KPI definitions, formulas and the dimensional model are in
[Livrable2_Belalia_et_Elkandali.pdf](Livrable2_Belalia_et_Elkandali.pdf).

---

## Architecture

```
 data/*.csv ──► load_source_data.py ──► DuckDB: source_data   (E + L)
                                              │
                         dbt seed ──► seeds   │   (enrichments)
                                              ▼
                     dbt build:  staging ──► intermediate ──► marts   (T)
                                 (views)     (views)          (tables = star schema)
                                                                 │
                                                                 ▼
                                          export_marts.py ──► Power BI dashboard
```

| Layer | Schema | Models | Role |
|---|---|---|---|
| Sources | `source_data` | 9 raw tables | Olist CSV files, loaded unchanged |
| Seeds | `seeds` | 2 | External enrichments (regions, holidays) |
| Staging | `staging` | 9 views `stg_*` | Cleaning and typing, one model per source |
| Intermediate | `intermediate` | 3 views `int_*` | Business rules: payments and reviews per order, delivery and validity flags |
| Marts | `marts` | 7 tables `fct_*`, `dim_*` | Star schema |

### Star schema

Two fact tables sharing five dimensions (constellation):

| Table | Grain | Rows |
|---|---|---|
| `fct_order_items` | 1 product of an order | 112,650 |
| `fct_orders` | 1 order | 99,441 |
| `dim_date` | 1 day (2016–2018), with holidays and retail events | 1,096 |
| `dim_customers` | 1 real customer (`customer_unique_id`) | 96,096 |
| `dim_sellers` | 1 seller | 3,095 |
| `dim_products` | 1 product | 32,951 |
| `dim_payment_types` | 1 payment type | 5 |

![Star schema (Livrable 2)](readme/images/star_schema_livrable2.png)

---

## How to reproduce

**Prerequisites:** Python 3.10 to 3.13 (tested with 3.13). No database server is needed:
DuckDB is a local file.

### 1. Clone and install

```powershell
git clone https://github.com/mohamedBelalia/Olist-dataset-analytics.git
cd Olist-dataset-analytics

python -m venv .venv
.venv\Scripts\activate            # macOS / Linux: source .venv/bin/activate
pip install -r requirements.txt   # dbt-core, dbt-duckdb, duckdb, holidays (pinned versions)
```

### 2. Download the data

The dataset is not versioned in this repository (about 120 MB).

1. Download it from Kaggle:
   <https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce>
2. Extract the **9 CSV files** into the `data/` folder.

### 3. Load and transform

```powershell
python load_source_data.py   # E + L: loads the 9 CSV files into projet_bi.duckdb (schema source_data)
dbt deps                     # installs dbt_utils
dbt build                    # T: seeds + staging + intermediate + marts, and runs all tests
```

Expected result:

```
Done. PASS=185 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=185
```

### 4. Documentation and lineage

```powershell
dbt docs generate
dbt docs serve               # opens http://localhost:8080
```

### 5. Dashboard

```powershell
python export_marts.py       # exports the star schema to exports/*.parquet
```

Open [dashboard/olist_dashboard.pbix](dashboard/olist_dashboard.pbix) in Power BI Desktop and
click **Refresh**. Model, measures and pages are described in
[readme/09_dashboard.md](readme/09_dashboard.md).

The connection profile is [profiles.yml](profiles.yml), in the project folder. dbt finds it
automatically when commands are run from this folder. It points to the local file
`projet_bi.duckdb` and contains no password.

These steps were tested on a clean copy of the repository (no database, no `target/`, no
`dbt_packages/`): loading, `dbt deps`, `dbt build` (185 / 185) and `dbt docs generate` all
succeed.

---

## Project structure

```
├── data/                        # Olist CSV files (not versioned, see step 2)
├── load_source_data.py          # E + L: CSV → DuckDB
├── explore_olist.py             # data exploration (figures of Livrable 2)
├── export_marts.py              # marts → exports/*.parquet for the dashboard
├── dashboard/                   # Power BI file + DAX measures
├── .github/workflows/ci.yml     # CI: dbt build on every pull request
├── ci/sample_data/              # small data sample used by the CI
├── scripts/
│   ├── create_ci_sample.py
│   └── generate_holidays_seed.py
├── seeds/                       # enrichments + _seeds.yml (provenance)
├── models/
│   ├── overview.md              # dbt docs homepage
│   ├── staging/                 # _sources.yml, _staging.yml, 9 stg_* models
│   ├── intermediate/            # _intermediate.yml, 3 int_* models
│   └── marts/                   # _marts.yml, 5 dim_* + 2 fct_* models
├── tests/                       # 5 singular business tests + _tests.yml
├── macros/
│   └── generate_schema_name.sql # readable schema names
├── readme/                      # detailed documentation, one file per step
├── dbt_project.yml
├── packages.yml / package-lock.yml
├── profiles.yml
└── requirements.txt
```

---

## Data sources and licenses

| Source | Content | License | Loaded as |
|---|---|---|---|
| [Olist – Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle) | ~100,000 orders 2016–2018, 9 CSV files | **CC BY-NC-SA 4.0** (non-commercial, attribution, share-alike) | dbt source `olist` |
| [IBGE – regional division of Brazil](https://www.ibge.gov.br/geociencias/organizacao-do-territorio/divisao-regional.html) | 27 states → 5 macro-regions | Public data of the Brazilian government | Seed `seed_state_region` |
| [`holidays` Python library](https://github.com/vacanza/holidays) v0.111 | Brazilian public holidays 2016–2018 | MIT | Seed `seed_holidays` (+ retail events computed by rule) |

The provenance of each seed (source, license, retrieval date, transformations) is recorded in
[seeds/_seeds.yml](seeds/_seeds.yml) and shown in `dbt docs`.

The Olist data is anonymized; no attempt was made to re-identify customers or sellers.

---

## Main cleaning choices

| Problem | Volume | Choice | Layer |
|---|---|---|---|
| Canceled or unavailable orders | 1,234 (1.2 %) | Kept, flagged `is_valid_order = 0`, excluded from sales KPIs | intermediate |
| Orders without a real delivery date | 2,965 (3.0 %) | Excluded from delay KPIs (`is_delivered = 0`) | intermediate |
| Duplicated geolocation | 1,000,163 rows for 19,015 prefixes | Average per zip prefix; 42 points outside Brazil removed | staging |
| Several reviews for one order | 547 orders | Most recent review kept | intermediate |
| Products without category | 610 (1.9 %) | Category `unknown` | staging |
| Untranslated categories | 2 | Translations added | staging |
| Several payments for one order | 2,961 (3.0 %) | Sum of amounts, max installments, main type = highest amount | intermediate |
| One customer, several `customer_id` | 99,441 ids for 96,096 customers | Grouped by `customer_unique_id` | marts |

Details: [readme/03](readme/03_staging_layer.md) and [readme/04](readme/04_intermediate_layer.md).

---

## Tests

**164 tests**, run by `dbt build`:

- **Uniqueness and non-nullity** of every key, in every layer.
- **Relationships** from every foreign key of both fact tables to its dimension.
- **5 singular business tests**: no delivery before purchase, `is_late` consistent with the
  dates, revenue and payments reconciled with the raw files, one row per real customer.
- Accepted values, ranges, and row-count checks between layers.

Details: [readme/06_business_tests.md](readme/06_business_tests.md).

**Continuous integration:** GitHub Actions rebuilds the pipeline and runs all the tests on a
sample of 889 orders, for every pull request and every push to `main`
([readme/11](readme/11_continuous_integration.md)).

---

## Key results

| KPI | Result |
|---|---|
| Revenue (valid orders, excluding freight) | 13.49 M BRL |
| Average basket | 137.42 BRL |
| Revenue share of the Sudeste region | 65.4 % |
| Late deliveries | 6.77 % (Nordeste 12.7 %, Sudeste 6.1 %) |
| Average delivery time | 12.5 days (Norte 22.5 days, Sudeste 10.7 days) |
| **Average score: on time vs late** | **4.29 vs 2.27, a delay costs about 2 stars** |
| Repeat customers | 3.04 % |
| Black Friday 2017 | about 9× the revenue of an average 2017 day |

---

## Detailed documentation (one file per step)

| Step | File |
|---|---|
| 0 – Git repository | [readme/00_git_repository.md](readme/00_git_repository.md) |
| 1 – Environment and raw data loading | [readme/01_environment_and_loading.md](readme/01_environment_and_loading.md) |
| 2 – Sources, seeds and packages | [readme/02_sources_seeds_packages.md](readme/02_sources_seeds_packages.md) |
| 3 – Staging layer | [readme/03_staging_layer.md](readme/03_staging_layer.md) |
| 4 – Intermediate layer | [readme/04_intermediate_layer.md](readme/04_intermediate_layer.md) |
| 5 – Marts (star schema) | [readme/05_marts_star_schema.md](readme/05_marts_star_schema.md) |
| 6 – Business tests | [readme/06_business_tests.md](readme/06_business_tests.md) |
| 7 – Documentation and lineage | [readme/07_documentation_lineage.md](readme/07_documentation_lineage.md) |
| 8 – Project README | [readme/08_project_readme.md](readme/08_project_readme.md) |
| 9 – Dashboard (Power BI) | [readme/09_dashboard.md](readme/09_dashboard.md) |
| 10 – Findings, recommendations and defense | [readme/10_findings_and_defense.md](readme/10_findings_and_defense.md) |
| 11 – Continuous integration | [readme/11_continuous_integration.md](readme/11_continuous_integration.md) |

---

## Team contributions

| Member | Contribution |
|---|---|
| Mohamed Belalia | *[to complete]* |
| Mohamed Elkandali | *[to complete]* |

Both members can explain every part of the project.

---

## Use of generative AI

As allowed by the assignment, a generative AI assistant (**Claude**, Anthropic) was used
during this project, to help write dbt models, tests and documentation, and to profile the
data. Every choice was reviewed, run and checked by the team (`dbt build`, 185 / 185), and
each member can explain every element delivered.
