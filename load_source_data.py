"""
Load the Olist CSV files into DuckDB, unchanged (schema source_data).

    python load_source_data.py                  # full dataset, from data/
    python load_source_data.py ci/sample_data   # small sample, used by the CI

The database is projet_bi.duckdb, unless the variable OLIST_DB gives another path
(profiles.yml reads the same variable).
"""
import os
import sys
from pathlib import Path

import duckdb

NB_FILES = 9

data_dir = Path(sys.argv[1] if len(sys.argv) > 1 else "data")
csv_files = sorted(data_dir.glob("*.csv"))
if len(csv_files) != NB_FILES:
    raise SystemExit(f"{data_dir}: {len(csv_files)} CSV files found, {NB_FILES} expected")

con = duckdb.connect(os.environ.get("OLIST_DB", "projet_bi.duckdb"))
con.execute("CREATE SCHEMA IF NOT EXISTS source_data")

for csv in csv_files:
    table = csv.stem.lower()
    con.execute(f"""
        CREATE OR REPLACE TABLE source_data.{table} AS
        SELECT * FROM read_csv_auto('{csv.as_posix()}', header=true)
    """)
    n = con.execute(f"SELECT COUNT(*) FROM source_data.{table}").fetchone()[0]
    print(f"source_data.{table}: {n} rows")

con.close()
