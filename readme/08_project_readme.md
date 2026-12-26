# Step 8 – Project README

## Goal

Meet the requirement *"Versioning: dbt project stored in a Git repository, **with a README
explaining how to reproduce it**"*, and gather in one place what the assignment asks to
declare: sources with their licenses, each member's contribution, and the use of
generative AI.

## What the main `README.md` contains

| Section | Answers |
|---|---|
| Business question | Livrable 2, section 1: the question, its 3 axes and 11 KPIs |
| Architecture | The ELT flow and the role of each dbt layer |
| Star schema | The 7 tables with grain and row counts, plus the Livrable 2 diagram |
| **How to reproduce** | Install → download data → load → `dbt deps` → `dbt build` → `dbt docs` |
| Project structure | What each folder holds |
| **Data sources and licenses** | Olist (CC BY-NC-SA 4.0), IBGE, `holidays` (MIT) – *"external sources must be cited with their license"* |
| Main cleaning choices | Livrable 2, section 4, with the dbt layer where each choice is applied |
| Tests | Summary of the 164 tests |
| Key results | First KPI values, computed from the marts |
| Step documentation | Links to the `readme/0X_*.md` files |
| **Team contributions** | *"explanation of the individual contribution"* (to complete by the team) |
| **Use of generative AI** | *"allowed provided it is declared"* |

## The star schema image

`readme/images/star_schema_livrable2.png` is the diagram of Livrable 2 (Figure 1), copied
from the project folder. Its editable source is `readme/images/star_schema_livrable2.drawio`
(open it with [draw.io](https://app.diagrams.net)).

## Reproduction test

The "How to reproduce" instructions were tested on a **clean copy** of the repository:
the versioned files only, with no database, no `target/`, no `dbt_packages/`, and only the
9 CSV files added to `data/`.

| Command | Result |
|---|---|
| `python load_source_data.py` | 9 tables loaded |
| `dbt deps` | dbt_utils 1.4.2 installed |
| `dbt seed` | `PASS=2` |
| `dbt build` | `PASS=185 WARN=0 ERROR=0` |
| `dbt docs generate` | Catalog written |

Someone who clones the repository and follows the README gets the same warehouse and the
same test results.
