"""
Export the star schema (marts schema of DuckDB) to files the dashboard tool can read.

    python export_marts.py            # Parquet files (recommended: keeps column types)
    python export_marts.py --csv      # CSV files (for tools without Parquet support)

Run from the projet_bi_dbt folder, after `dbt build`. Files are written to exports/.
"""
import sys
from pathlib import Path

import duckdb

TABLES = [
    "fct_orders",
    "fct_order_items",
    "dim_date",
    "dim_customers",
    "dim_sellers",
    "dim_products",
    "dim_payment_types",
]

fmt = "csv" if "--csv" in sys.argv else "parquet"
out_dir = Path("exports")
out_dir.mkdir(exist_ok=True)

con = duckdb.connect("projet_bi.duckdb", read_only=True)
for table in TABLES:
    path = out_dir / f"{table}.{fmt}"
    options = "(FORMAT csv, HEADER true)" if fmt == "csv" else "(FORMAT parquet)"
    con.execute(f"COPY marts.{table} TO '{path.as_posix()}' {options}")
    n = con.execute(f"SELECT COUNT(*) FROM marts.{table}").fetchone()[0]
    print(f"{path}: {n} rows")
con.close()
