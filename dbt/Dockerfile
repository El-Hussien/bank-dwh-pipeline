FROM python:3.12-slim

# Same pins as airflow/Dockerfile, so both environments run identical dbt versions.
# (dbt-core 1.12 needs a ~55 MB build-time download; 1.11 does not.)
RUN pip install --no-cache-dir --only-binary=:all: --retries 10 --timeout 120 \
      dbt-core==1.11.17 dbt-postgres==1.11.0
WORKDIR /dbt
ENTRYPOINT ["dbt"]
