"""Load the nine CSV files from data/ into PostgreSQL. Run sql/01_schema.sql first."""
import os
import pandas as pd
from sqlalchemy import create_engine, text

# Example: postgresql+psycopg2://user:password@localhost:5432/dbname
engine = create_engine(os.environ["DATABASE_URL"])
SCHEMA = "ecommerce_analytics"

# Parent tables come first so that foreign keys are satisfied
TABLES = {
    "customers": ["customer_signup_date", "last_order_date"],
    "products": ["product_launch_date"],
    "marketing_campaigns": ["campaign_start_date", "campaign_end_date"],
    "orders": ["order_date"],
    "order_items": [],
    "payments": ["payment_date"],
    "shipments": ["dispatch_date", "expected_delivery_date", "actual_delivery_date"],
    "returns": ["return_date"],
    "customer_reviews": ["review_date"],
}

for table, date_columns in TABLES.items():
    with engine.connect() as conn:
        if conn.execute(text(f"SELECT COUNT(*) FROM {SCHEMA}.{table}")).scalar_one():
            print(f"Skipped {table}: already has data")
            continue
    df = pd.read_csv(f"data/{table}.csv")
    for col in date_columns:
        df[col] = pd.to_datetime(df[col], format="mixed", errors="coerce")
    df.to_sql(table, engine, schema=SCHEMA, if_exists="append", index=False, chunksize=500)
    print(f"Loaded {table}: {len(df)} rows")
