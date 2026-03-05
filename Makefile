.PHONY: demo core finance marketing

DBT_PROFILES_DIR := $(PWD)/profiles
DBT_LOOM_WAREHOUSE_PATH := $(PWD)/warehouse/analytics.duckdb
CORE_PROJECT_MANIFEST_PATH := $(PWD)/projects/core_project/target/manifest.json
FINANCE_LOOM_CONFIG := $(PWD)/projects/finance_project/dbt_loom.config.yml
MARKETING_LOOM_CONFIG := $(PWD)/projects/marketing_project/dbt_loom.config.yml
DBT := $(PWD)/.venv/bin/dbt
PY := $(PWD)/.venv/bin/python

demo:
	./scripts/run_dbt_demo.sh

core:
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) $(DBT) seed --project-dir projects/core_project
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) $(DBT) run --project-dir projects/core_project
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) $(DBT) test --project-dir projects/core_project

finance: core
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) DBT_LOOM_CONFIG=$(FINANCE_LOOM_CONFIG) CORE_PROJECT_MANIFEST_PATH=$(CORE_PROJECT_MANIFEST_PATH) $(DBT) seed --project-dir projects/finance_project
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) DBT_LOOM_CONFIG=$(FINANCE_LOOM_CONFIG) CORE_PROJECT_MANIFEST_PATH=$(CORE_PROJECT_MANIFEST_PATH) $(DBT) run --project-dir projects/finance_project
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) DBT_LOOM_CONFIG=$(FINANCE_LOOM_CONFIG) CORE_PROJECT_MANIFEST_PATH=$(CORE_PROJECT_MANIFEST_PATH) $(DBT) test --project-dir projects/finance_project
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) DBT_LOOM_CONFIG=$(FINANCE_LOOM_CONFIG) CORE_PROJECT_MANIFEST_PATH=$(CORE_PROJECT_MANIFEST_PATH) $(DBT) docs generate --project-dir projects/finance_project
	cd projects/finance_project && $(PY) ../../scripts/mark_external_nodes_for_docs.py && $(PY) ../../scripts/flag_external_nodes.py

marketing: core
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) DBT_LOOM_CONFIG=$(MARKETING_LOOM_CONFIG) CORE_PROJECT_MANIFEST_PATH=$(CORE_PROJECT_MANIFEST_PATH) $(DBT) seed --project-dir projects/marketing_project
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) DBT_LOOM_CONFIG=$(MARKETING_LOOM_CONFIG) CORE_PROJECT_MANIFEST_PATH=$(CORE_PROJECT_MANIFEST_PATH) $(DBT) run --project-dir projects/marketing_project
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) DBT_LOOM_CONFIG=$(MARKETING_LOOM_CONFIG) CORE_PROJECT_MANIFEST_PATH=$(CORE_PROJECT_MANIFEST_PATH) $(DBT) test --project-dir projects/marketing_project
	DBT_PROFILES_DIR=$(DBT_PROFILES_DIR) DBT_LOOM_WAREHOUSE_PATH=$(DBT_LOOM_WAREHOUSE_PATH) DBT_LOOM_CONFIG=$(MARKETING_LOOM_CONFIG) CORE_PROJECT_MANIFEST_PATH=$(CORE_PROJECT_MANIFEST_PATH) $(DBT) docs generate --project-dir projects/marketing_project
	cd projects/marketing_project && $(PY) ../../scripts/mark_external_nodes_for_docs.py && $(PY) ../../scripts/flag_external_nodes.py
