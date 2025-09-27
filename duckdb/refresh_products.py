#!/usr/bin/env python3
"""
Refresh products table in DuckDB for Rill
"""
import duckdb
import time
import os

def refresh_products():
    conn = duckdb.connect('/shared/paimon_data.duckdb')

    try:
        # Configure S3 settings
        conn.execute("INSTALL httpfs;")
        conn.execute("LOAD httpfs;")
        conn.execute("SET s3_endpoint='minio:9000';")
        conn.execute("SET s3_access_key_id='admin';")
        conn.execute("SET s3_secret_access_key='password123';")
        conn.execute("SET s3_use_ssl=false;")
        conn.execute("SET s3_url_style='path';")

        # Drop and recreate table with fresh data
        conn.execute("DROP TABLE IF EXISTS products_current;")

        result = conn.execute("""
        CREATE TABLE products_current AS
        WITH latest_products AS (
          SELECT
            id,
            name,
            price,
            ROW_NUMBER() OVER (PARTITION BY id ORDER BY id) as rn
          FROM read_parquet('s3://warehouse/cdc_db.db/products_sink/bucket-*/data-*.parquet')
        )
        SELECT id, name, price
        FROM latest_products
        WHERE rn = 1;
        """)

        count = conn.execute("SELECT COUNT(*) FROM products_current").fetchone()[0]
        print(f"✅ Refreshed products_current table with {count} products")

    except Exception as e:
        print(f"❌ Error refreshing products: {e}")
    finally:
        conn.close()

if __name__ == "__main__":
    while True:
        refresh_products()
        time.sleep(60)  # Refresh every minute