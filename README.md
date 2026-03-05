# dbt-loom Multi-Project Demo (dbt Core + DuckDB + uv)

This repository demonstrates a dbt Mesh-style setup on dbt Core with `dbt-loom`.

Companion article: https://blog.pmunhoz.com/dbt/dbt-multi-project-dbt-loom

- `core_project` is the upstream project exposing `core.dim_customers` as `access: public`
- `finance_project` consumes `core_project` via `ref('core_project', 'dim_customers')`
- `marketing_project` also consumes `core_project` to show fan-out dependencies
- all projects use the same DuckDB file (`warehouse/analytics.duckdb`) to simulate one shared warehouse

## Layout

- `projects/core_project`
- `projects/finance_project`
- `projects/marketing_project`
- `profiles/profiles.yml`
- `scripts/run_dbt_demo.sh`
- `.github/workflows/dbt-mesh-demo.yml`
- `Makefile`

## Prerequisites

- Python 3.13+
- [uv](https://docs.astral.sh/uv/)

## Install dependencies

```bash
uv sync
```

## Run demo (one command)

```bash
make demo
```

Equivalent:

```bash
scripts/run_dbt_demo.sh
```

The script performs:

1. `core_project`: `dbt seed`, `dbt run`, `dbt test`
2. `finance_project`: `dbt seed`, `dbt run`, `dbt test`, `dbt docs generate`, marks external docs nodes, external-node report
3. `marketing_project`: `dbt seed`, `dbt run`, `dbt test`, `dbt docs generate`, marks external docs nodes, external-node report
4. DuckDB assertions for:
   - `core.dim_customers`
   - `finance.fct_revenue_by_customer`
   - `marketing.fct_clicks_by_customer`

## Manual run

```bash
export DBT_PROFILES_DIR=$(pwd)/profiles
export DBT_LOOM_WAREHOUSE_PATH=$(pwd)/warehouse/analytics.duckdb
export CORE_PROJECT_MANIFEST_PATH=$(pwd)/projects/core_project/target/manifest.json

cd projects/core_project
../../.venv/bin/dbt seed
../../.venv/bin/dbt run
../../.venv/bin/dbt test

cd ../finance_project
../../.venv/bin/dbt seed
../../.venv/bin/dbt run
../../.venv/bin/dbt test
../../.venv/bin/dbt docs generate
../../.venv/bin/python ../../scripts/mark_external_nodes_for_docs.py
../../.venv/bin/python ../../scripts/flag_external_nodes.py

cd ../marketing_project
../../.venv/bin/dbt seed
../../.venv/bin/dbt run
../../.venv/bin/dbt test
../../.venv/bin/dbt docs generate
../../.venv/bin/python ../../scripts/mark_external_nodes_for_docs.py
../../.venv/bin/python ../../scripts/flag_external_nodes.py
```

## CI workflow

`.github/workflows/dbt-mesh-demo.yml` demonstrates deployment order:

1. `core_project` builds and uploads:
   - `projects/core_project/target/manifest.json`
   - `warehouse/analytics.duckdb`
2. downstream job downloads both artifacts and runs `finance_project` and `marketing_project`

This mirrors the multi-repo pattern where upstream publishes a manifest and downstream projects consume it.
Because DuckDB is file-based, the warehouse file must also be transferred across CI jobs. In cloud warehouses (Snowflake/BigQuery/Redshift), downstream jobs would connect to the same persistent warehouse directly and only need the manifest metadata contract.

## Notes

- dbt-loom config file is `dbt_loom.config.yml` (underscore)
- both downstream projects load `$CORE_PROJECT_MANIFEST_PATH`
- DuckDB path is configured via `DBT_LOOM_WAREHOUSE_PATH` (set automatically in `make` targets and `scripts/run_dbt_demo.sh`)
- downstream manifest path is configured via `CORE_PROJECT_MANIFEST_PATH` (set automatically in `make` targets, CI workflow, and `scripts/run_dbt_demo.sh`)
- `dbt_loom.config.yml` supports environment variable expansion, which is how `$CORE_PROJECT_MANIFEST_PATH` is resolved at runtime
- `core_project` includes tests on `dim_customers.customer_id` (`not_null`, `unique`) in addition to model contract enforcement
- docs manifests are patched so injected upstream nodes are visibly prefixed with `[EXTERNAL]` and tagged with `meta.loom_external: true`
- post-docs reports are written to `target/external_nodes_report.{json,md}` in downstream projects
- `scripts/flag_external_nodes.py --fail-on-external` can be used as a governance check in CI to fail builds when unexpected external dependencies appear
