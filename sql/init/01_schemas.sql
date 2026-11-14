-- Warehouse layers inside the bank_dwh database
--   staging : data exactly as loaded from the source systems
--   core    : cleaned, conformed, modeled data
--   mart    : reporting-ready tables
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS core;
CREATE SCHEMA IF NOT EXISTS mart;
