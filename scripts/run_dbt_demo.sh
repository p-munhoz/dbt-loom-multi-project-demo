#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DB_PATH="$ROOT_DIR/warehouse/analytics.duckdb"
VENV_DBT="$ROOT_DIR/.venv/bin/dbt"
VENV_PY="$ROOT_DIR/.venv/bin/python"

if [[ ! -x "$VENV_DBT" ]]; then
  echo "dbt executable not found at $VENV_DBT"
  echo "Run: uv sync"
  exit 1
fi

export DBT_PROFILES_DIR="$ROOT_DIR/profiles"
export DBT_LOOM_WAREHOUSE_PATH="$DB_PATH"
export CORE_PROJECT_MANIFEST_PATH="$ROOT_DIR/projects/core_project/target/manifest.json"

echo "[1/5] Running core_project seed + run + test"
cd "$ROOT_DIR/projects/core_project"
"$VENV_DBT" seed
"$VENV_DBT" run
"$VENV_DBT" test

echo "[2/5] Running finance_project seed + run + test + docs"
cd "$ROOT_DIR/projects/finance_project"
"$VENV_DBT" seed
"$VENV_DBT" run
"$VENV_DBT" test
"$VENV_DBT" docs generate
"$VENV_PY" "$ROOT_DIR/scripts/mark_external_nodes_for_docs.py"
"$VENV_PY" "$ROOT_DIR/scripts/flag_external_nodes.py"

echo "[3/5] Running marketing_project seed + run + test + docs"
cd "$ROOT_DIR/projects/marketing_project"
"$VENV_DBT" seed
"$VENV_DBT" run
"$VENV_DBT" test
"$VENV_DBT" docs generate
"$VENV_PY" "$ROOT_DIR/scripts/mark_external_nodes_for_docs.py"
"$VENV_PY" "$ROOT_DIR/scripts/flag_external_nodes.py"

echo "[4/5] Validating tables/data in DuckDB"
"$VENV_PY" - <<PY
import duckdb
import math

con = duckdb.connect(r"$DB_PATH")

core = con.sql("""
    select customer_id, customer_name, customer_tier
    from core.dim_customers
    order by customer_id
""").fetchall()

finance = con.sql("""
    select customer_id, customer_name, customer_tier, total_revenue
    from finance.fct_revenue_by_customer
    order by customer_id
""").fetchall()

marketing = con.sql("""
    select customer_id, customer_name, customer_tier, total_clicks
    from marketing.fct_clicks_by_customer
    order by customer_id
""").fetchall()

expected_core = [
    (1, "Alice", "Gold"),
    (2, "Bob", "Silver"),
    (3, "Carol", "Gold"),
    (4, "David", "Bronze"),
]

expected_finance = [
    (1, "Alice", "Gold", 200.0),
    (2, "Bob", "Silver", 40.0),
    (3, "Carol", "Gold", 220.0),
    (4, "David", "Bronze", 15.25),
]

expected_marketing = [
    (1, "Alice", "Gold", 7),
    (2, "Bob", "Silver", 4),
    (3, "Carol", "Gold", 10),
    (4, "David", "Bronze", 1),
]

if core != expected_core:
    raise SystemExit(f"core.dim_customers mismatch. got={core}")

if len(finance) != len(expected_finance):
    raise SystemExit(f"finance.fct_revenue_by_customer row count mismatch. got={len(finance)}")

for got, expected in zip(finance, expected_finance):
    if got[:3] != expected[:3] or not math.isclose(got[3], expected[3], rel_tol=0, abs_tol=1e-9):
        raise SystemExit(f"finance.fct_revenue_by_customer mismatch. got={finance}")

if marketing != expected_marketing:
    raise SystemExit(f"marketing.fct_clicks_by_customer mismatch. got={marketing}")

print("core.dim_customers:", core)
print("finance.fct_revenue_by_customer:", finance)
print("marketing.fct_clicks_by_customer:", marketing)
PY

echo "[5/5] Success: dbt run completed and DuckDB validation passed"
