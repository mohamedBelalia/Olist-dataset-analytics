import duckdb
from pathlib import Path

con = duckdb.connect("projet_bi.duckdb")
con.execute("CREATE SCHEMA IF NOT EXISTS source_data")

for csv in sorted(Path("data").glob("*.csv")):
    table = csv.stem.lower()
    con.execute(f"""
        CREATE OR REPLACE TABLE source_data.{table} AS
        SELECT * FROM read_csv_auto('{csv.as_posix()}', header=true)
    """)
    n = con.execute(f"SELECT COUNT(*) FROM source_data.{table}").fetchone()[0]
    print(f"source_data.{table}: {n} lignes")

con.close()