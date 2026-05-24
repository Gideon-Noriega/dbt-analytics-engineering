# dbt Analytics Engineering Showcase

A production-grade dbt project demonstrating advanced analytics engineering patterns
for a SaaS product analytics platform. Transforms raw events, subscriptions, and
payments into business-ready analytics marts.

## Architecture

```
+-------------------------------------------------------------------------+
|                         DATA PIPELINE OVERVIEW                          |
+-------------------------------------------------------------------------+
|                                                                         |
|  +----------+    +--------------+    +---------------+    +---------+  |
|  |  Sources |--->|   Staging    |--->| Intermediate  |--->|  Marts  |  |
|  |          |    |              |    |               |    |         |  |
|  | postgres |    | stg_events   |    | int_sessions  |    | finance |  |
|  | stripe   |    | stg_users    |    | int_user_     |    | market- |  |
|  | segment  |    | stg_payments |    |   engagement  |    |  ing    |  |
|  |          |    | stg_plans    |    | int_revenue   |    | product |  |
|  +----------+    +--------------+    +---------------+    +---------+  |
|       |                                                        |        |
|       |          +--------------+    +---------------+         |        |
|       +--------->|  Snapshots   |    |   Metrics     |<--------+        |
|                  |  (SCD Type2) |    |(Semantic Layer)|                  |
|                  +--------------+    +---------------+                  |
|                                                                         |
|  +------------------------------------------------------------------+  |
|  |  Cross-cutting: Macros | Tests | Docs | Contracts | Governance   |  |
|  +------------------------------------------------------------------+  |
+-------------------------------------------------------------------------+
```

## Features Demonstrated

### Data Modeling
- **Incremental Models** - merge, delete+insert, insert_overwrite strategies
- **Snapshots** - SCD Type 2 change tracking on subscriptions and pricing
- **Custom Materializations** - rolling window aggregation materialization
- **Contracts** - enforced column types and constraints on mart models

### Code Quality
- **Custom Macros** - generate_schema_name, surrogate_key, pivot, date_spine
- **Generic Tests** - custom schema tests (recency, accepted_range, not_null_where)
- **Singular Tests** - business logic validation queries
- **Unit Tests** - dbt native unit tests for transformation logic
- **Pre/Post Hooks** - grant permissions, log model runs, analyze tables

### Governance
- **Model Contracts** - enforced schemas on public-facing marts
- **Access Control** - model access modifiers (public, protected, private)
- **Tags and Selectors** - DAG management for targeted runs
- **Documentation** - doc blocks, column descriptions, lineage

### Observability
- **Source Freshness** - automated freshness checks with warn/error thresholds
- **Exposures** - downstream dependency mapping (dashboards, ML models)
- **Metrics** - semantic layer metric definitions (revenue, churn, engagement)

## Quick Start

### Prerequisites
- Docker and Docker Compose
- Python 3.9+
- dbt-core 1.7+

### Setup

```bash
git clone https://github.com/yourusername/dbt-analytics-engineering.git
cd dbt-analytics-engineering
docker-compose up -d
pip install dbt-postgres==1.7.0
dbt deps
cp .env.example .env
make build
```

### Common Commands

```bash
make run            # dbt run (all models)
make test           # dbt test (all tests)
make build          # dbt build (run + test)
make docs           # generate and serve docs
make snapshot       # run snapshots
make freshness      # check source freshness
make incremental    # run only incremental models
make marts          # run only mart models
make lint           # sqlfluff lint
```

## DAG Visualization

```
Sources --> Staging --> Intermediate --> Marts
                |                         |
                +--> Snapshots            +--> Metrics/Exposures
```

**Selection syntax examples:**
```bash
dbt run --select tag:daily              # Daily refresh models
dbt run --select marts.finance          # Finance mart only
dbt run --select +fct_revenue           # fct_revenue and all upstream
dbt run --select staging+               # Staging and all downstream
dbt test --select tag:critical          # Critical tests only
```

## Project Structure

```
.
|-- analyses/           Ad-hoc analytical queries
|-- macros/             Custom Jinja macros
|-- models/
|   |-- staging/        1:1 source transformations
|   |-- intermediate/   Business logic joins and aggregations
|   |-- marts/          Final analytics tables
|   |   |-- finance/    Revenue, MRR, churn metrics
|   |   |-- marketing/  Attribution, cohorts, campaigns
|   |   +-- product/    Usage, engagement, features
|   +-- metrics/        Semantic layer definitions
|-- seeds/              Reference data (CSV)
|-- snapshots/          SCD Type 2 tracking
|-- tests/              Singular and generic tests
|-- scripts/            Utility scripts
|-- docs/               Extended documentation
+-- .github/workflows/  CI/CD pipelines
```

## Key Design Decisions

1. **Incremental strategy selection**: merge for dimensions (upserts), delete+insert
   for facts (idempotent reloads), insert_overwrite for partitioned aggregates.

2. **Contract enforcement**: Only on mart-level models consumed by downstream tools.
   Staging and intermediate remain flexible for rapid iteration.

3. **Testing pyramid**: Generic tests for data quality gates, singular tests for
   business rules, unit tests for transformation correctness.

4. **Schema isolation**: Custom generate_schema_name ensures dev/CI/prod isolation
   without manual configuration.

## License

MIT
