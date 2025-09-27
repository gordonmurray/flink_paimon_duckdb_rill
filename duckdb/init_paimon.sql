-- Initialize DuckDB for Paimon/S3 access
INSTALL httpfs;
LOAD httpfs;

-- Configure S3 settings for MinIO
SET s3_endpoint='minio:9000';
SET s3_access_key_id='admin';
SET s3_secret_access_key='password123';
SET s3_use_ssl=false;
SET s3_url_style='path';

-- Create a view for Paimon products data
CREATE OR REPLACE VIEW paimon_products_s3 AS
SELECT
    id,
    name,
    price
FROM read_parquet('s3://warehouse/cdc_db.db/products_sink/bucket-*/data-*.parquet')
WHERE __file_row_number__ = (
    SELECT MAX(__file_row_number__)
    FROM read_parquet('s3://warehouse/cdc_db.db/products_sink/bucket-*/data-*.parquet') p2
    WHERE p2.id = read_parquet.id
);