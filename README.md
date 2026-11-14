# Bank Data Warehouse Pipeline

End-to-end, fully on-prem data engineering project (runs locally with Docker Compose):
batch DWH on the Berka banking dataset, a streaming fraud-alert pipeline on PaySim,
and an optional local-LLM analyst layer.

> Status: Phase 1 in progress (warehouse foundation).

## Quick start

```powershell
Copy-Item .env.example .env      # then edit the password in .env
docker compose up -d
docker compose ps                # postgres should become "healthy"
```

## Layers

| Schema  | Purpose                                  |
|---------|------------------------------------------|
| staging | Raw data as loaded from source           |
| core    | Cleaned and modeled (dimensions / facts) |
| mart    | Reporting-ready tables                   |

## Roadmap

- [ ] Phase 1: Berka DWH, Airflow orchestration, dbt models and tests, CI
- [ ] Phase 2: PaySim streaming via Kafka, fraud alerts
- [ ] Phase 3: Local LLM / RAG analyst layer
