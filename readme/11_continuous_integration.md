# Step 11 – Continuous integration (GitHub Actions)

## Goal

Rebuild and test the whole pipeline automatically, on a clean machine, for every pull
request and every push to `main`. A broken model is seen before it is merged.

## Files

| File | Role |
|---|---|
| `.github/workflows/ci.yml` | The steps GitHub runs |
| `scripts/create_ci_sample.py` | Creates the data sample from the full dataset |
| `ci/sample_data/*.csv` | The sample (889 orders, under 1 MB), versioned |
| `ci/README.md` | License and attribution of the sample |
| `load_source_data.py` | Now accepts another data folder, and stops if a CSV file is missing |
| `profiles.yml` | Database path can be changed with the `OLIST_DB` variable |

## What the CI does

```
install Python 3.13 → pip install → load ci/sample_data → dbt deps → dbt build
```

If one test fails, `dbt build` returns an error and the run is red.

## The data sample

The full dataset (about 120 MB) is not in the repository, so the CI uses a sample.

- **Consistent:** orders are chosen first, then only their items, payments, reviews,
  customers, products, sellers and zip codes are kept. Sampling each file separately would
  break the `relationships` tests.
- **Contains the difficult cases:** several payments or reviews, no payment, every order
  status, late deliveries, missing or untranslated categories, malformed cities, points
  outside Brazil. The script stops if a listed order case is missing.
- **Repeatable:** orders are sorted by `md5(order_id)`, so the script always gives the same files.
- Orders of the one seller whose city is an e-mail address are left out, to avoid publishing it.

## Run the same check locally

Use another database file, otherwise the sample **replaces the full data** in
`projet_bi.duckdb`:

```powershell
$env:OLIST_DB = "ci.duckdb"
python load_source_data.py ci/sample_data
dbt build
Remove-Item Env:OLIST_DB      # back to projet_bi.duckdb
```

## Checks done

| Check | Result |
|---|---|
| Sample, clean copy of the project | `PASS=185 ERROR=0` |
| Full dataset, clean copy of the project | `PASS=185 ERROR=0` |
| Join added on purpose in `fct_order_items` that duplicates lines | 3 tests fail, including `assert_revenue_matches_source` |

## Limits

- The CI checks the logic, not the KPI values: run `dbt build` on the full data before
  publishing figures.
- Power BI (DAX measures, visuals) is not tested.
- To block a merge when the CI is red, add a rule on GitHub: *Settings → Rules → Rulesets*,
  require the status check `dbt-build` on `main`.
