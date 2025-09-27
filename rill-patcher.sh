#!/bin/sh
# Rill Catalog Patcher - Automatically handles DuckDB catalog prefix issues
# This script waits for Rill to start, discovers the catalog alias, and patches the model

RILL_HOST="rill"
RILL_PORT="9009"
RILL_URL="http://${RILL_HOST}:${RILL_PORT}"
MODEL_FILE="/app/models/paimon_products.sql"
REFRESH_INTERVAL=60

echo "Starting Rill Catalog Patcher..."
echo "Will wait for Rill to be ready at ${RILL_URL}"

# Wait for Rill to be ready
wait_for_rill() {
    echo "Waiting for Rill to start..."
    max_retries=30
    retry_count=0

    while [ $retry_count -lt $max_retries ]; do
        if curl -s -f "${RILL_URL}/v1/ping" > /dev/null 2>&1; then
            echo "Rill is ready!"
            return 0
        fi
        echo "Waiting for Rill... (attempt $((retry_count + 1))/$max_retries)"
        sleep 10
        retry_count=$((retry_count + 1))
    done

    echo "ERROR: Rill did not start in time"
    return 1
}

# Discover the DuckDB catalog alias
discover_catalog() {
    echo "Discovering DuckDB catalog alias..."

    # Query to find the catalog name
    CATALOG=$(curl -s "${RILL_URL}/v1/instances/default/query" \
        -H "Content-Type: application/json" \
        -d '{"sql":"SELECT DISTINCT table_catalog FROM information_schema.tables WHERE table_name = '\''paimon_data'\'' LIMIT 1;"}' \
        2>/dev/null | jq -r '.data[0].table_catalog // empty')

    if [ -z "$CATALOG" ]; then
        echo "WARNING: Could not find catalog for paimon_data table"
        echo "Retrying with __sentinel__ table..."

        CATALOG=$(curl -s "${RILL_URL}/v1/instances/default/query" \
            -H "Content-Type: application/json" \
            -d '{"sql":"SELECT DISTINCT table_catalog FROM information_schema.tables WHERE table_name = '\''__sentinel__'\'' LIMIT 1;"}' \
            2>/dev/null | jq -r '.data[0].table_catalog // empty')
    fi

    if [ -z "$CATALOG" ]; then
        echo "ERROR: Could not discover catalog alias"
        return 1
    fi

    echo "Found catalog: $CATALOG"
    return 0
}

# Patch the model file with the correct catalog
patch_model() {
    echo "Patching model file with catalog: $CATALOG"

    # Replace __CATALOG__ placeholder with actual catalog
    sed -i "s/__CATALOG__/${CATALOG}/g" "$MODEL_FILE"

    # Also handle any existing catalog references
    sed -i "s/main[a-f0-9]*\.paimon_data/${CATALOG}.paimon_data/g" "$MODEL_FILE"

    echo "Model file patched successfully"

    # Verify the patch
    echo "Current model SQL:"
    cat "$MODEL_FILE"
}

# Refresh the Paimon data table
refresh_data() {
    echo "Refreshing Paimon data from S3..."

    # Re-create the table with fresh data
    REFRESH_SQL="CREATE OR REPLACE TABLE paimon_data AS SELECT * FROM read_parquet('s3://warehouse/cdc_db.db/products_sink/bucket-*/data-*.parquet');"

    curl -s "${RILL_URL}/v1/instances/default/query" \
        -H "Content-Type: application/json" \
        -d "{\"sql\":\"${REFRESH_SQL}\"}" > /dev/null 2>&1

    # Get count for verification
    COUNT=$(curl -s "${RILL_URL}/v1/instances/default/query" \
        -H "Content-Type: application/json" \
        -d '{"sql":"SELECT COUNT(*) as count FROM paimon_data;"}' \
        2>/dev/null | jq -r '.data[0].count // 0')

    echo "Data refreshed. Current record count: $COUNT"
}

# Main loop
main() {
    # Wait for Rill to be ready
    if ! wait_for_rill; then
        echo "Failed to connect to Rill. Exiting."
        exit 1
    fi

    # Initial setup
    sleep 5  # Give Rill time to initialize connectors

    if ! discover_catalog; then
        echo "Failed to discover catalog. Will retry in next iteration."
    else
        patch_model
    fi

    # Continuous refresh loop
    echo "Starting refresh loop (every ${REFRESH_INTERVAL} seconds)..."
    while true; do
        sleep $REFRESH_INTERVAL

        # Check if catalog has changed (e.g., after restart)
        OLD_CATALOG="$CATALOG"
        if discover_catalog && [ "$OLD_CATALOG" != "$CATALOG" ]; then
            echo "Catalog changed from $OLD_CATALOG to $CATALOG"
            patch_model
        fi

        # Refresh data
        refresh_data

        echo "Waiting ${REFRESH_INTERVAL} seconds before next refresh..."
    done
}

# Run the main function
main