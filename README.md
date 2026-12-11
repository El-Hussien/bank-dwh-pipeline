# Bank Data Warehouse Pipeline

[![CI](https://github.com/El-Hussien/bank-dwh-pipeline/actions/workflows/ci.yml/badge.svg)](https://github.com/El-Hussien/bank-dwh-pipeline/actions/workflows/ci.yml)

An end-to-end data engineering project on a real (anonymized) Czech bank dataset:
raw files are loaded, profiled, modeled into a star schema, published as reporting marts,
orchestrated with Airflow and verified by 87 automated checks. Everything runs locally
with Docker Compose, in the spirit of banks that keep their data in their own data centers:
**no cloud services involved.**

## Highlights

- **1,056,320 transactions** refreshed end to end in about **30 seconds** on a laptop.
- **87 automated checks** (5 lookup seeds, 12 models, 70 tests). A failing check stops the pipeline.
- **Profiling-driven modeling:** the raw data was profiled first, and every cleaning rule below
  comes from a measured finding, not an assumption.
- **Reproducible:** CI builds the whole warehouse from scratch on every push, using a synthetic
  dataset with the same file format and exactly the same row counts as the real data.

## Architecture

```mermaid
flowchart LR
    A["Raw Berka files<br/>(8 .asc files)"] -->|"COPY"| B[("staging<br/>raw, all TEXT")]
    B -->|"dbt"| C[("core<br/>star schema")]
    C -->|"dbt"| D[("mart<br/>reporting tables")]
    E{{"Airflow DAG<br/>bank_dwh_pipeline"}} -.->|"orchestrates"| B
    E -.-> C
    E -.-> D
```

| Layer | What it holds |
|---|---|
| `staging` | The source files exactly as delivered: every column is text, plus lineage columns. Staging never rejects or reinterprets data. |
| `ref` | Lookup tables (dbt seeds) that translate the Czech codes into readable values. |
| `core` | Cleaned, typed star schema: facts and dimensions. |
| `mart` | Reporting tables built for business questions. |

### Pipeline (Airflow DAG `bank_dwh_pipeline`)

1. **create_staging_tables**: (re)creates the staging tables, so the pipeline works on an empty database.
2. **load_staging**: reloads the raw files, all-or-nothing.
3. **reconcile_staging**: compares loaded row counts with the published Berka counts. A mismatch fails the run *before* bad data reaches the models.
4. **dbt_build**: seeds, core, marts and every data test. A failing test fails the run.

### Data model

| Model | Grain |
|---|---|
| `core.fct_transaction` | one row per transaction (1,056,320). `signed_amount` carries direction: credit +, debit - |
| `core.fct_loan` | one row per loan, with decoded status |
| `core.fct_standing_order` | one row per standing payment order |
| `core.dim_account`, `dim_client`, `dim_district`, `dim_card`, `dim_date` | one row per entity. Gender and birth date are decoded from the Czech birth number |
| `core.bridge_disposition` | client-to-account permissions (many-to-many) |
| `mart.mart_account_monthly` | account x month with activity: cash flow, overdrafts, interest, fees |
| `mart.mart_account_summary` | lifetime view per account (account 360) |
| `mart.mart_loan_portfolio` | one row per loan with borrower, region and cost of credit |

![Row counts in the warehouse](docs/images/warehouse-row-counts.png)

<!-- Add after saving the screenshot as docs/images/airflow-dag-run.png:
![Airflow DAG run](docs/images/airflow-dag-run.png)
-->

## Data

The [Berka dataset](http://sorry.vse.cz/~berka/challenge/pkdd1999/berka.htm) (PKDD'99 Discovery Challenge; the original site is sometimes offline) is an anonymized
extract of a Czech bank, 1993-1998: 4,500 accounts, 5,369 clients, 682 loans, 892 cards,
6,471 standing orders and about 1 million transactions. **It is not included in this repository.**

## Data quality findings

Profiling the raw data (see `sql/staging/04_profile_staging.sql`) shaped the model:

| Finding | How it is handled |
|---|---|
| All keys are unique and there are no orphan rows across the 8 relationships | Enforced by `unique`, `not_null` and `relationships` tests on every run |
| Three different kinds of "empty" in `k_symbol` (empty string, whitespace-only, NULL) | All normalised to `UNSPECIFIED` |
| `VYBER` appears as a transaction **type** (16,666 rows), besides `PRIJEM` and `VYDAJ` | Treated as a debit. Validated against the running balance: no credit ever lowered it and no debit ever raised it (`assert_direction_matches_balance_movement`) |
| About 1.3% of rows (5,296 of 406,941 order-certain rows) do not change the running balance by exactly their amount, mostly interest credits (about 21% of them) | Kept as delivered. A warning test fires if the rate exceeds 2%. No "closing balance" is offered, because the source has no reliable order within a day |
| `?` placeholders in two district columns (one district) | Converted to NULL |
| Gender is encoded in the birth number (women: month + 50) | Decoded once, in `dim_client` |
| 2,999 negative balances | Legitimate overdrafts, kept |

## Testing

- **Row-count reconciliation** after loading (`sql/staging/03_reconcile_staging.sql`).
- **dbt tests:** uniqueness, not-null, referential integrity and accepted values on every model.
- **Lookup seeds** translate codes. A code missing from a lookup produces NULL and fails a test,
  so new unmapped codes cannot slip through silently.
- **Core vs staging** and **marts vs core** reconciliation tests (rows, sums, amounts).
- **Direction test:** the credit/debit logic is checked against the source's own running balance.
- **CI** (GitHub Actions) rebuilds everything from an empty database on each push.

## Run it yourself

**Prerequisites:** Docker Desktop and Git. Tested on Windows 11 with the WSL 2 backend (PowerShell commands below).

```powershell
git clone https://github.com/El-Hussien/bank-dwh-pipeline.git
cd bank-dwh-pipeline
Copy-Item .env.example .env        # then set POSTGRES_PASSWORD (letters and digits only)
```

**1. Get the data** into `data/raw/berka/`:

```powershell
cd data\raw
$ProgressPreference = 'SilentlyContinue'
Invoke-WebRequest -UseBasicParsing -Uri "https://web.archive.org/web/20070214120527id_/http://lisp.vse.cz/pkdd99/DATA/data_berka.zip" -OutFile data_berka.zip
Expand-Archive data_berka.zip -DestinationPath berka
cd ..\..
```

**2. Start the database:**

```powershell
docker compose up -d
```

**3a. Run with Airflow** (adds three containers, so leave a few GB of memory free):

```powershell
docker compose --profile airflow build airflow-init
docker compose --profile airflow up -d
```

Open <http://localhost:8080> (login `admin` / `admin`, or the values in `.env`), unpause
`bank_dwh_pipeline` and trigger it.

**3b. Or run from the command line:**

```powershell
docker compose exec -T postgres sh -c 'psql -U $POSTGRES_USER -d $POSTGRES_DB -v ON_ERROR_STOP=1 -f /sql/staging/01_create_staging.sql'
docker compose exec -T postgres sh -c 'psql -U $POSTGRES_USER -d $POSTGRES_DB -v ON_ERROR_STOP=1 -f /sql/staging/02_load_berka.sql'
docker compose exec -T postgres sh -c 'psql -U $POSTGRES_USER -d $POSTGRES_DB -f /sql/staging/03_reconcile_staging.sql'
docker compose run --rm dbt build
```

Then explore with `sql/analysis/01_example_queries.sql` (loan risk by region, cash-flow trend,
overdraft rates, borrower segments).

**No data download?** Generate a synthetic stand-in with the same format and row counts
(this is what CI uses): `python ci/generate_sample_data.py data/raw/berka`

## Design decisions

- **Staging is all TEXT.** Loading can never fail on dirty values, and all interpretation lives in one reviewed place (core).
- **Code lookups are seeds, not `CASE` statements:** reviewable, reusable and testable.
- **Business keys for now.** Phase 2 adds a second source system, so keys will move to hashes that include the source system name.
- **Marts only use order-independent measures** (sums, counts, minimums), for the data reason in the findings above.
- **Airflow runs the lean `LocalExecutor`** (3 containers instead of the official 8) so it fits on a 16 GB laptop. dbt runs in its own virtualenv inside the Airflow image, so its dependencies cannot conflict with Airflow's.
- **dbt is pinned to 1.11.x.** Version 1.12 depends on a package that downloads about 55 MB during the build, which fails on slow connections. Everything is pinned in the Dockerfiles.

## Repository layout

```
.github/workflows/ci.yml    CI: builds and tests the warehouse from scratch
airflow/                    Dockerfile (Airflow + dbt venv) and the DAG
ci/generate_sample_data.py  Synthetic Berka-format data for CI
dbt/                        models (core, mart), seeds, tests, macros
sql/init/                   database bootstrap (schemas, Airflow metadata DB)
sql/staging/                tables, loader, reconciliation, profiling, diagnostics
sql/analysis/               example business queries
docker-compose.yml          Postgres, dbt, and the Airflow services (profile "airflow")
```

## Roadmap

- [x] **Phase 1:** batch warehouse on Berka, orchestration, tests and CI
- [ ] **Phase 2:** PaySim transaction stream through Kafka (change data capture), fraud rules and alerts
- [ ] **Phase 3:** local, open-source LLM as an analyst assistant over the alerts (no data leaves the machine)
