# Architecture

## Data Platform Stack

| Layer | Technology | Purpose |
|-------|-----------|--------|
| Ingestion | Fivetran, Segment | Extract and load |
| Transformation | dbt | Model, test, document |
| Warehouse | PostgreSQL | Storage and compute |
| Orchestration | Airflow | Schedule and monitor |
| BI | Metabase | Visualization |
| Monitoring | Elementary | Data observability |

## Model Layers

### Staging
- One model per source table
- Materialized as views

### Intermediate
- Complex business logic and joins
- Materialized as tables

### Marts
- Contracted schemas with enforced types
- Access controls via grants

## Incremental Strategies

| Strategy | Use Case |
|----------|----------|
| merge | Slowly updating dimensions |
| delete+insert | Append-heavy event data |
| insert_overwrite | Partition-level refreshes |

## Governance

- Model contracts enforce column types
- Access modifiers control references
- Tags enable selective DAG execution
- Selectors group models for workflows
