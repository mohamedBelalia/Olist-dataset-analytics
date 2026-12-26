# Step 1 – Environment and raw data loading (E + L)

## Goal

Answer task 4 of the assignment: *"the raw files are loaded into the data warehouse
(E and L), then transformed by dbt (T)"*. This step covers the **E** and **L**: setting
up a reproducible Python environment, loading the 9 Olist CSV files into DuckDB, and
checking that dbt can connect to it.

## Technical choices

| Choice | Why |
|---|---|
| **DuckDB** as the data warehouse | A single local file (`projet_bi.duckdb`): no server to install, fast on ~1.5 M rows, and supported by dbt via `dbt-duckdb`. |
| **Pinned versions** in `requirements.txt` | Anyone cloning the project installs exactly the versions we tested. |
| **`profiles.yml` inside the project** | The connection only points to a local file (no password), so it can be versioned. dbt looks for `profiles.yml` in the current folder first. |
| **Separate `source_data` schema** | Raw data stays apart from the schemas dbt creates (staging, intermediate, marts). |

`requirements.txt`:

```
dbt-core==1.12.6
dbt-duckdb==1.11.1
duckdb==2.0.0
```

## How to reproduce

From the `projet_bi_dbt/` folder (Windows PowerShell; Python 3.10 to 3.13):

```powershell
# 1. Create and activate the virtual environment
python -m venv .venv
.venv\Scripts\activate

# 2. Install dbt-core, the DuckDB adapter and DuckDB
pip install -r requirements.txt

# 3. Download the 9 Olist CSV files into data/ (see 00_git_repository.md)

# 4. Load the CSV files into DuckDB (E + L)
python load_source_data.py

# 5. Check the dbt connection
dbt debug
```

On macOS or Linux, activate the environment with `source .venv/bin/activate`.

## How `load_source_data.py` works

For each CSV file in `data/`, the script:

1. creates the `source_data` schema if it does not exist;
2. creates (or replaces) the table `source_data.<file_name>` with DuckDB's
   `read_csv_auto`, which detects column types automatically;
3. prints the number of rows loaded.

`CREATE OR REPLACE` makes it **idempotent**: running it again rebuilds the tables
without duplicating rows. The script is the same one used in Livrable 1 and Livrable 2.

## Result

```
source_data.olist_customers_dataset: 99441 lignes
source_data.olist_geolocation_dataset: 1000163 lignes
source_data.olist_order_items_dataset: 112650 lignes
source_data.olist_order_payments_dataset: 103886 lignes
source_data.olist_order_reviews_dataset: 99224 lignes
source_data.olist_orders_dataset: 99441 lignes
source_data.olist_products_dataset: 32951 lignes
source_data.olist_sellers_dataset: 3095 lignes
source_data.product_category_name_translation: 71 lignes
```

`dbt debug` ends with `Connection test: OK connection ok` and `All checks passed!`.

## Notes on the loaded data

- **Dates** (`order_purchase_timestamp`, `order_delivered_customer_date`, ...) are
  detected as `TIMESTAMP`, so delay calculations can be done directly in SQL.
- **Zip code prefixes** are kept as `VARCHAR`, which preserves leading zeros
  (e.g. `01310`). They are joined as text with the geolocation table.
- **Reviews**: the CSV has 104,720 text lines but only 99,224 reviews. Some comments
  contain line breaks inside quotes, and `read_csv_auto` handles them correctly.
