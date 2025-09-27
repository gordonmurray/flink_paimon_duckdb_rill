-- Paimon CDC Pipeline Setup
-- Create Paimon catalog pointing to MinIO

CREATE CATALOG paimon_catalog WITH (
  'type' = 'paimon',
  'warehouse' = 's3://warehouse/',
  's3.endpoint' = 'http://minio:9000',
  's3.access-key' = 'admin',
  's3.secret-key' = 'password123',
  's3.path.style.access' = 'true'
);

USE CATALOG paimon_catalog;

-- Create database
CREATE DATABASE IF NOT EXISTS cdc_db;

-- Switch back to default catalog for CDC source
USE CATALOG default_catalog;

-- Create CDC source table for MySQL products
CREATE TABLE mysql_products (
    id INT PRIMARY KEY NOT ENFORCED,
    name STRING,
    price DECIMAL(10,2)
) WITH (
    'connector' = 'mysql-cdc',
    'hostname' = 'flink_iceberg_anomaly_pipeline_paimon-mariadb-1',
    'port' = '3306',
    'username' = 'root',
    'password' = 'rootpassword',
    'database-name' = 'mydatabase',
    'table-name' = 'products',
    'server-time-zone' = 'UTC'
);

-- Switch to Paimon catalog for sink table
USE CATALOG paimon_catalog;
USE cdc_db;

-- Create Paimon sink table
CREATE TABLE products_sink (
    id INT PRIMARY KEY NOT ENFORCED,
    name STRING,
    price DECIMAL(10,2)
) WITH (
    'bucket' = '2'
);

-- Start CDC job by inserting from source to sink
INSERT INTO paimon_catalog.cdc_db.products_sink SELECT * FROM default_catalog.default_database.mysql_products;