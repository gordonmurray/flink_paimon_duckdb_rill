#!/bin/bash

echo "Starting Flink MySQL to Paimon CDC Pipeline Setup"
echo "================================================="

# Wait for services to be ready
echo "Waiting for services to be healthy..."
sleep 10

# Copy SQL file to jobmanager
echo "Copying SQL scripts to jobmanager container..."
docker cp sql/setup_paimon_cdc.sql flink-jobmanager:/tmp/setup_paimon_cdc.sql

# Execute CDC setup
echo "Setting up Paimon CDC pipeline..."
docker exec flink-jobmanager /opt/flink/bin/sql-client.sh embedded <<EOF
-- Setup Paimon catalog
CREATE CATALOG paimon_catalog WITH (
    'type' = 'paimon',
    'warehouse' = 's3://warehouse/',
    's3.endpoint' = 'http://minio:9000',
    's3.access-key' = 'admin',
    's3.secret-key' = 'password123',
    's3.path.style.access' = 'true'
);

USE CATALOG paimon_catalog;
CREATE DATABASE IF NOT EXISTS cdc_db;
USE cdc_db;

-- Create Paimon sink table
CREATE TABLE IF NOT EXISTS products_sink (
    id INT,
    name STRING,
    price DECIMAL(10,2),
    PRIMARY KEY (id) NOT ENFORCED
) WITH (
    'bucket' = '4',
    'changelog-producer' = 'input',
    'write-buffer-size' = '256 mb'
);

-- Switch to default catalog for CDC source
USE CATALOG default_catalog;

-- Create MySQL CDC source
CREATE TABLE mysql_products (
    id INT,
    name STRING,
    price DECIMAL(10,2),
    PRIMARY KEY (id) NOT ENFORCED
) WITH (
    'connector' = 'mysql-cdc',
    'hostname' = 'mariadb',
    'port' = '3306',
    'username' = 'root',
    'password' = 'rootpassword',
    'database-name' = 'mydatabase',
    'table-name' = 'products',
    'server-time-zone' = 'UTC',
    'scan.startup.mode' = 'initial'
);

-- Start CDC streaming job
INSERT INTO paimon_catalog.cdc_db.products_sink
SELECT id, name, price
FROM mysql_products;
EOF

echo ""
echo "CDC Pipeline Setup Complete!"
echo "============================"
echo ""
echo "Monitor the job at: http://localhost:8081"
echo ""
echo "To verify data in Paimon:"
echo "1. docker exec flink-jobmanager /opt/flink/bin/sql-client.sh"
echo ""
echo "To check MinIO storage:"
echo "docker exec minio mc ls --recursive local/warehouse/"