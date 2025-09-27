#!/usr/bin/env python3
"""
Test DuckDB connection to MinIO and Paimon data
"""

import duckdb
import os

def test_s3_connection():
    # Create DuckDB connection
    conn = duckdb.connect(':memory:')

    print("1. Installing and loading httpfs extension...")
    conn.execute("INSTALL httpfs;")
    conn.execute("LOAD httpfs;")

    print("2. Configuring S3 settings for MinIO...")
    conn.execute("SET s3_endpoint='minio:9000';")
    conn.execute("SET s3_access_key_id='admin';")
    conn.execute("SET s3_secret_access_key='password123';")
    conn.execute("SET s3_use_ssl=false;")
    conn.execute("SET s3_url_style='path';")

    print("3. Testing basic S3 connectivity...")
    try:
        # List contents of warehouse bucket
        result = conn.execute("""
            SELECT *
            FROM read_parquet('s3://warehouse/**/*.parquet')
            LIMIT 5
        """).fetchall()

        print("✅ Successfully connected to MinIO!")
        print(f"Found {len(result)} sample rows:")
        for row in result:
            print(f"  {row}")

    except Exception as e:
        print(f"❌ Error connecting to MinIO: {e}")

        # Try alternative approaches
        print("\n4. Attempting to list bucket contents...")
        try:
            result = conn.execute("SELECT * FROM glob('s3://warehouse/*')").fetchall()
            print(f"Found paths: {result}")
        except Exception as e2:
            print(f"❌ Cannot list bucket: {e2}")

    conn.close()

if __name__ == "__main__":
    test_s3_connection()