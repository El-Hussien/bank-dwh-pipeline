"""
### Bank DWH pipeline

Runs the whole warehouse refresh in order, and stops at the first failure:

1. **create_staging_tables**: (re)create the `staging` tables, so the pipeline also works on an
   empty database.
2. **load_staging**: reload the raw Berka files into the `staging` schema (all-or-nothing).
3. **reconcile_staging**: compare loaded row counts with the published Berka counts.
   Any mismatch fails the run *before* bad data can reach the models.
4. **dbt_build**: seeds, `core` star schema, `mart` reporting tables and every data test.
   A failing test fails the run; warnings are reported but do not.
"""
from __future__ import annotations

import logging
import os
from datetime import datetime, timedelta
from pathlib import Path

from airflow.sdk.exceptions import AirflowFailException
from airflow.providers.common.sql.operators.sql import SQLExecuteQueryOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG, task

log = logging.getLogger(__name__)

# Locations inside the Airflow containers (overridable for local testing).
SQL_DIR = os.environ.get("BANK_DWH_SQL_DIR", "/opt/airflow/sql")
DBT_DIR = os.environ.get("BANK_DWH_DBT_DIR", "/opt/airflow/dbt")
DBT_BIN = os.environ.get("DBT_BIN", "/home/airflow/dbt_venv/bin/dbt")
CONN_ID = "bank_dwh"  # defined by the AIRFLOW_CONN_BANK_DWH environment variable

with DAG(
    dag_id="bank_dwh_pipeline",
    description="Load Berka raw files, reconcile, then build and test the warehouse with dbt",
    schedule="@daily",
    start_date=datetime(2026, 1, 1),
    catchup=False,
    max_active_runs=1,
    default_args={
        "owner": "data-engineering",
        "retries": 1,
        "retry_delay": timedelta(minutes=1),
    },
    template_searchpath=[SQL_DIR],
    tags=["bank-dwh", "berka"],
    doc_md=__doc__,
) as dag:

    create_staging_tables = SQLExecuteQueryOperator(
        task_id="create_staging_tables",
        conn_id=CONN_ID,
        sql="staging/01_create_staging.sql",
        autocommit=True,
    )

    load_staging = SQLExecuteQueryOperator(
        task_id="load_staging",
        conn_id=CONN_ID,
        sql="staging/02_load_berka.sql",
        autocommit=True,  # the script manages its own BEGIN ... COMMIT
    )

    @task
    def reconcile_staging() -> dict:
        """Fail the run if any staging table's row count differs from the expected one."""
        query = Path(SQL_DIR, "staging", "03_reconcile_staging.sql").read_text()
        rows = PostgresHook(postgres_conn_id=CONN_ID).get_records(query)
        for table_name, expected, actual, status in rows:
            log.info("%-16s expected=%-8s actual=%-8s %s", table_name, expected, actual, status)
        mismatches = [r for r in rows if r[3] != "OK"]
        if mismatches:
            raise AirflowFailException(
                "Row-count reconciliation failed for: " + ", ".join(r[0] for r in mismatches)
            )
        return {r[0]: r[2] for r in rows}  # loaded row counts, visible in the XCom tab

    dbt_build = BashOperator(
        task_id="dbt_build",
        bash_command=f"cd {DBT_DIR} && {DBT_BIN} build",
        append_env=True,  # keep the DBT_HOST / DBT_USER ... variables set on the container
        env={
            "DBT_PROFILES_DIR": DBT_DIR,
            "DBT_TARGET_PATH": "/tmp/dbt_target",  # keep build artifacts out of the repo folder
            "DBT_LOG_PATH": "/tmp/dbt_logs",
            "DBT_SEND_ANONYMOUS_USAGE_STATS": "False",
        },
    )

    create_staging_tables >> load_staging >> reconcile_staging() >> dbt_build
