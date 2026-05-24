#!/usr/bin/env python3
"""Validate dbt model contracts against actual database schemas."""
import os, sys
try:
    import yaml
except ImportError:
    os.system("pip install pyyaml")
    import yaml
try:
    import psycopg2
except ImportError:
    os.system("pip install psycopg2-binary")
    import psycopg2


def get_connection():
    return psycopg2.connect(
        host=os.getenv("DBT_HOST", "localhost"),
        port=os.getenv("DBT_PORT", "5432"),
        user=os.getenv("DBT_USER", "dbt_user"),
        password=os.getenv("DBT_PASSWORD", "dbt_password"),
        dbname=os.getenv("DBT_DBNAME", "saas_analytics"),
    )


def get_table_columns(conn, schema, table):
    cur = conn.cursor()
    cur.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns
        WHERE table_schema = %s AND table_name = %s
        ORDER BY ordinal_position
    """, (schema, table))
    columns = cur.fetchall()
    cur.close()
    return {col[0]: {"type": col[1], "nullable": col[2]} for col in columns}


def load_contract_models():
    contracted = []
    models_dir = os.path.join(os.path.dirname(__file__), "..", "models")
    for root, dirs, files in os.walk(models_dir):
        for f in files:
            if f.endswith(".yml") or f.endswith(".yaml"):
                path = os.path.join(root, f)
                with open(path) as fh:
                    try:
                        content = yaml.safe_load(fh)
                    except yaml.YAMLError:
                        continue
                if not content or "models" not in content:
                    continue
                for model in content.get("models", []):
                    config = model.get("config", {})
                    contract = config.get("contract", {})
                    if contract.get("enforced"):
                        contracted.append(model)
    return contracted


def validate():
    conn = get_connection()
    models = load_contract_models()
    errors = []
    print(f"Validating {len(models)} contracted models...\n")
    for model in models:
        name = model["name"]
        schema = model.get("config", {}).get("schema", "analytics")
        columns_spec = model.get("columns", [])
        actual_cols = get_table_columns(conn, schema, name)
        if not actual_cols:
            errors.append(f"  [{name}] Table not found in schema '{schema}'")
            continue
        print(f"  Checking {schema}.{name}...")
        for col_spec in columns_spec:
            col_name = col_spec["name"]
            expected_type = col_spec.get("data_type", "").lower()
            if col_name not in actual_cols:
                errors.append(f"  [{name}] Missing column: {col_name}")
            elif expected_type and expected_type not in actual_cols[col_name]["type"]:
                errors.append(f"  [{name}] Type mismatch for {col_name}: expected '{expected_type}', got '{actual_cols[col_name]["type"]}'")
    conn.close()
    if errors:
        print(f"\nContract violations found ({len(errors)}):")
        for err in errors:
            print(f"  {err}")
        sys.exit(1)
    else:
        print("\nAll contracts valid!")
        sys.exit(0)


if __name__ == "__main__":
    validate()
