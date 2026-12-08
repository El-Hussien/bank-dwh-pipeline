FROM apache/airflow:3.4.0

# dbt lives in its own virtualenv so its dependencies can never conflict with Airflow's.
# The DAG calls it by full path: /home/airflow/dbt_venv/bin/dbt
#
# Pinned to dbt-core 1.11.x on purpose: 1.12 depends on a package that has no prebuilt
# wheels and downloads ~55 MB while building, which fails on slow connections.
# --only-binary makes pip fail fast instead of compiling; --retries/--timeout cope with
# flaky networks.
RUN python -m venv /home/airflow/dbt_venv \
 && /home/airflow/dbt_venv/bin/pip install --no-cache-dir --only-binary=:all: \
      --retries 10 --timeout 120 \
      dbt-core==1.11.17 dbt-postgres==1.11.0
